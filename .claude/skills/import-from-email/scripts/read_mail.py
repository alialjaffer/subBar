import argparse
import datetime
import email
import email.policy
import email.utils
import html
import imaplib
import mailbox
import pathlib
import re
import ssl
import subprocess
import sys

SERVICE = "subbar-import-email"
SKIPPED = {"trash", "deleted messages", "junk", "spam", "drafts", "sent", "sent messages", "outbox"}
INVISIBLE = dict.fromkeys([*range(0x200B, 0x2010), 0x2060, 0xFEFF, 0xAD, 0x34F])
PAGE = 50
LONGEST = 3000


class Query:
    def __init__(self, text):
        period = re.search(r"newer_than:(\d+)([dmy])", text)
        self.since = None
        if period:
            days = int(period[1]) * {"d": 1, "m": 31, "y": 366}[period[2]]
            self.since = datetime.date.today() - datetime.timedelta(days=days)
        rest = re.sub(r"\w+_than:\S+", " ", text)
        self.field = "SUBJECT" if "subject:" in rest else "FROM" if "from:" in rest else "TEXT"
        rest = re.sub(r"(subject|from):", " ", rest)
        found = re.findall(r'"([^"]+)"|([^\s()"]+)', rest)
        self.terms = [a or b for a, b in found if (a or b) not in ("OR", "AND")]


class Server:
    def __init__(self, provider, account, port):
        password = saved_password(account)
        if provider == "icloud":
            self.mail = imaplib.IMAP4_SSL("imap.mail.me.com", 993, timeout=30)
        else:
            self.mail = imaplib.IMAP4("127.0.0.1", port, timeout=30)
            local = ssl.create_default_context()
            local.check_hostname = False
            local.verify_mode = ssl.CERT_NONE
            self.mail.starttls(local)
        self.mail.login(account, password)
        self.folders = self.find_folders()

    def find_folders(self):
        folders = []
        for line in self.mail.list()[1]:
            parts = re.match(rb'\((.*?)\) (?:"[^"]*"|NIL) (.+)', line or b"")
            if not parts:
                continue
            flags, name = parts[1].decode().lower().split(), parts[2].decode().strip()
            plain = name.strip('"')
            if "\\all" in flags or plain == "All Mail":
                return [name]
            hidden = {"\\noselect", "\\trash", "\\junk", "\\drafts", "\\sent"}.intersection(flags)
            if not hidden and plain.lower() not in SKIPPED:
                folders.append(name)
        return folders

    def search(self, query):
        found = {}
        for number, folder in enumerate(self.folders):
            if self.mail.select(folder, readonly=True)[0] != "OK":
                continue
            ids = set()
            for term in query.terms:
                limits = ["SINCE", query.since.strftime("%d-%b-%Y")] if query.since else []
                self.mail.literal = term.encode()
                answer = self.mail.uid("SEARCH", "CHARSET", "UTF-8", *limits, query.field)[1][0]
                ids.update((answer or b"").split())
            ordered = sorted(ids, key=int)
            for start in range(0, len(ordered), 200):
                group = b",".join(ordered[start:start + 200]).decode()
                fields = "(UID BODY.PEEK[HEADER.FIELDS (DATE FROM TO SUBJECT)])"
                for part in self.mail.uid("FETCH", group, fields)[1]:
                    if isinstance(part, tuple):
                        uid = re.search(rb"UID (\d+)", part[0])[1].decode()
                        found[f"{number}:{uid}"] = parse(part[1])
        return found

    def read(self, wanted):
        number, uid = wanted.split(":")
        self.mail.select(self.folders[int(number)], readonly=True)
        for part in self.mail.uid("FETCH", str(int(uid)), "(BODY.PEEK[])")[1]:
            if isinstance(part, tuple):
                return parse(part[1])
        return None


class Files:
    def __init__(self, path):
        self.messages = {}
        root = pathlib.Path(path).expanduser()
        for file in sorted(root.rglob("*")) if root.is_dir() else [root]:
            if not file.is_file():
                continue
            if file.suffix == ".eml":
                self.keep(file.read_bytes())
            elif file.suffix == ".mbox" or file.name == "mbox":
                for message in mailbox.mbox(file):
                    self.keep(message.as_bytes())

    def keep(self, data):
        self.messages[str(len(self.messages) + 1)] = parse(data)

    def search(self, query):
        def matches(message):
            if query.since and (day(message) or query.since) < query.since:
                return False
            if query.field == "TEXT":
                text = f"{message['from']}\n{message['subject']}\n{body(message)}"
            else:
                text = str(message[query.field.lower()])
            return any(term.lower() in text.lower() for term in query.terms)
        return {key: message for key, message in self.messages.items() if matches(message)}

    def read(self, wanted):
        return self.messages.get(wanted)


def parse(data):
    return email.message_from_bytes(data, policy=email.policy.default)


def saved_password(account):
    if sys.platform == "darwin":
        command = ["security", "find-generic-password", "-s", SERVICE, "-a", account, "-w"]
    else:
        command = ["secret-tool", "lookup", "service", SERVICE, "account", account]
    result = subprocess.run(command, capture_output=True, text=True)
    if result.returncode or not result.stdout.strip():
        sys.exit(f"No saved password for {account}. See references/connect.md.")
    return result.stdout.strip()


def day(message):
    try:
        return email.utils.parsedate_to_datetime(str(message["date"])).date()
    except (TypeError, ValueError):
        return None


def body(message):
    part = message.get_body(("plain", "html"))
    if part is None:
        return ""
    try:
        text = part.get_content()
    except (LookupError, UnicodeDecodeError):
        text = part.get_payload(decode=True).decode("utf-8", "replace")
    if part.get_content_type() == "text/html":
        text = re.sub(r"(?is)<(style|script|head)\b.*?</\1>", " ", text)
        text = re.sub(r"(?i)<(br|/p|/tr|/div|/h\d|/li)[^>]*>", "\n", text)
        text = html.unescape(re.sub(r"<[^>]+>", " ", text))
    lines = (re.sub(r"\s+", " ", line).strip() for line in text.translate(INVISIBLE).splitlines())
    return "\n".join(line for line in lines if line)


def main():
    parser = argparse.ArgumentParser(description="Search and read email. It cannot change or send anything.")
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--icloud", metavar="ADDRESS")
    source.add_argument("--proton", metavar="ADDRESS", help="needs Proton Mail Bridge")
    source.add_argument("--files", metavar="PATH", help="a folder or file with exported .eml or .mbox email")
    parser.add_argument("--port", type=int, default=1143, help="the IMAP port of Proton Mail Bridge")
    commands = parser.add_subparsers(dest="command", required=True)
    search = commands.add_parser("search")
    search.add_argument("query")
    search.add_argument("page", nargs="?", type=int, default=1)
    commands.add_parser("read").add_argument("ids", nargs="+")
    options = parser.parse_args()

    if options.files:
        mail = Files(options.files)
    else:
        provider = "icloud" if options.icloud else "proton"
        mail = Server(provider, options.icloud or options.proton, options.port)

    if options.command == "read":
        for wanted in options.ids:
            message = mail.read(wanted)
            if message is None:
                print(f"{wanted}: not found")
                continue
            print(f"ID: {wanted}\nDate: {day(message)}\nFrom: {message['from']}\nTo: {message['to']}")
            print(f"Subject: {message['subject']}\n\n{body(message)[:LONGEST]}\n{'-' * 40}")
        return

    found = mail.search(Query(options.query))
    newest = sorted(found.items(), key=lambda item: str(day(item[1]) or ""), reverse=True)
    pages = max(1, -(-len(newest) // PAGE))
    print(f"{len(newest)} emails, page {options.page} of {pages}")
    for key, message in newest[(options.page - 1) * PAGE:options.page * PAGE]:
        print(f"{key}  {day(message)}  {str(message['from'])[:60]}  |  {str(message['subject'])[:90]}")


if __name__ == "__main__":
    try:
        main()
    except (imaplib.IMAP4.error, OSError) as error:
        sys.exit(f"The mailbox could not be read: {error}")
