const skipped = [
    "trash", "bin", "wastebasket", "deleted messages", "deleted items", "junk", "junk email", "spam", "drafts",
    "sent", "sent mail", "sent messages", "sent items", "outbox", "notes",
]
const personal = [
    "gmail.com", "googlemail.com", "icloud.com", "me.com", "mac.com", "outlook.com", "hotmail.com", "live.com",
    "msn.com", "yahoo.com", "proton.me", "protonmail.com", "gmx.net", "gmx.de", "aol.com",
]
const pageSize = 50
const longest = 3000
const shortWord = 4
const usage = `usage: osascript -l JavaScript read_mail.js accounts
       osascript -l JavaScript read_mail.js search ACCOUNT QUERY [PAGE]
       osascript -l JavaScript read_mail.js senders ACCOUNT [QUERY]
       osascript -l JavaScript read_mail.js read ACCOUNT ID...
ACCOUNT is an email address, or "local" for the mailboxes On My Mac.`

function run(words) {
    const [command, account, ...rest] = words
    const mail = Application("Mail")
    if (command === "accounts") return accounts(mail)
    if (!account || !["search", "senders", "read"].includes(command) || (command !== "senders" && !rest.length)) return usage
    const boxes = mailboxes(mail, account.toLowerCase())
    if (command === "read") return rest.map(id => read(boxes, id)).join("\n")
    const found = find(boxes, parse(rest[0] || ""))
    return command === "senders" ? senders(found) : page(found, Number(rest[1] || 1))
}

function accounts(mail) {
    const lines = mail.accounts().filter(account => account.enabled()).map(account => account.name() + ": " + addresses(account).join(", "))
    return lines.concat("On My Mac: local").join("\n")
}

function addresses(account) {
    return (account.emailAddresses() || []).map(address => address.toLowerCase())
}

function mailboxes(mail, wanted) {
    if (wanted === "local") return mail.mailboxes()
    const matches = mail.accounts().filter(account => account.enabled() && addresses(account).includes(wanted))
    if (!matches.length) throw new Error("Mail has no account with the address " + wanted)
    return matches.map(account => account.mailboxes()).sort((a, b) => b.length - a.length)[0]
}

function parse(text) {
    const period = text.match(/newer_than:(\d+)([dmy])/)
    const days = period ? period[1] * { d: 1, m: 31, y: 366 }[period[2]] : null
    const rest = text.replace(/\w+_than:\S+/g, " ")
    const words = rest.replace(/(subject|from):/g, " ").match(/"[^"]+"|[^\s()"]+/g) || []
    return {
        since: days ? new Date(Date.now() - days * 864e5) : new Date(0),
        fields: rest.includes("subject:") ? ["subject"] : rest.includes("from:") ? ["sender"] : ["subject", "sender"],
        terms: words.filter(word => word !== "OR" && word !== "AND").map(word => word.replace(/"/g, "").toLowerCase()),
    }
}

function find(boxes, query) {
    const all = boxes.findIndex(box => box.name() === "All Mail")
    const found = []
    boxes.forEach((box, index) => {
        if (all >= 0 ? index !== all : skipped.includes(box.name().toLowerCase())) return
        const list = box.messages
        const dates = list.dateReceived(), from = list.sender(), subjects = list.subject(), ids = list.id()
        dates.forEach((date, at) => {
            const email = { id: index + ":" + ids[at], date, sender: from[at] || "", subject: subjects[at] || "" }
            if (date >= query.since && matches(email, query)) found.push(email)
        })
    })
    return found.sort((a, b) => b.date - a.date)
}

function matches(email, query) {
    const text = query.fields.map(field => email[field]).join("\n").toLowerCase()
    const words = () => text.split(/[^\p{L}\p{N}]+/u)
    return !query.terms.length || query.terms.some(term => term.length < shortWord ? words().includes(term) : text.includes(term))
}

function page(found, number) {
    const pages = Math.max(1, Math.ceil(found.length / pageSize))
    const lines = found.slice((number - 1) * pageSize, number * pageSize)
        .map(email => [email.id, day(email.date), email.sender.slice(0, 60), "|", email.subject.slice(0, 90)].join("  "))
    return [found.length + " emails, page " + number + " of " + pages].concat(lines).join("\n")
}

function senders(found) {
    const companies = {}
    found.forEach(email => {
        const parts = email.sender.match(/^(.*?)\s*<?([^<\s]+)@([^>\s]+)>?$/)
        const domain = parts ? parts[3].toLowerCase() : ""
        if (!domain || personal.includes(domain)) return
        const key = parts[1].replace(/"/g, "").slice(0, 40) + "  " + domain
        const days = companies[key] = companies[key] || []
        days.push(day(email.date))
    })
    const lines = Object.entries(companies).sort((a, b) => b[1].length - a[1].length)
        .map(([key, days]) => days.length + "  " + days[days.length - 1] + " to " + days[0] + "  " + key)
    return [lines.length + " companies. Addresses at personal email providers are left out."].concat(lines).join("\n")
}

function read(boxes, id) {
    const [box, number] = id.split(":").map(Number)
    try {
        const email = boxes[box].messages.byId(number)
        const text = (email.content() || "").replace(/[\u{200B}-\u{200F}\u{2060}\u{FEFF}\u{AD}\u{34F}\u{FFFC}]/gu, "")
            .split(/[\r\n]+/).map(line => line.replace(/\s+/g, " ").trim()).filter(Boolean).join("\n")
        const head = ["ID: " + id, "Date: " + day(email.dateReceived()), "From: " + email.sender(), "Subject: " + email.subject()]
        return head.concat("", text.slice(0, longest), "-".repeat(40)).join("\n")
    } catch (error) {
        return id + ": could not be read"
    }
}

function day(date) {
    return [date.getFullYear(), date.getMonth() + 1, date.getDate()].map(part => String(part).padStart(2, "0")).join("-")
}
