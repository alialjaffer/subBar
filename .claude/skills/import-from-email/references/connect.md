# Connect to a mailbox

Use this when you cannot search the person's email yet. Ask which provider they use, and give them only the steps for that one.

Take the first way that fits:

1. **You already have a tool for this mailbox.** Use it.
2. **The account is already in the Mail app of a Mac, and you can run commands there.** Use `scripts/read_mail.js`. No sign-in, and nothing to install.
3. **Gmail or Outlook.** Use the connector of your app. The person signs in to Google or Microsoft in the browser (OAuth).
4. **iCloud, or Proton with a paid plan, on a Mac.** Add the account to the Mail app, and use the script.
5. **Anything else.** Use an exported file.

Only the Mail app that comes with macOS can be read this way. There is no Gmail app for the Mac, and the apps of Outlook and Proton Mail do not let other programs read email. Do not look into their files.

Apple and Proton have no connector or MCP server of their own. Others publish MCP servers for them, and those get a password to all of the person's email. Do not suggest one.

## Rules

- The person signs in, not you. Never ask for a password or a code in the chat, and do not accept one. If they paste one, tell them to change it.
- Search only the account that the person names. Do not search a work or school account unless they name it.
- Many connectors can also send and delete. Ask the person to turn those tools off, or to require approval for each use.
- Do not install anything to read email. Everything below is part of macOS, of your app, or comes from the provider.

## The Mail app on a Mac

The script needs only what every Mac has. It reads through the Mail app, so it never sees a password. It has no code to send, move, delete or mark an email.

1. See which accounts Mail has. macOS may ask the person whether your app can control Mail. They must allow it.

   ```sh
   osascript -l JavaScript scripts/read_mail.js accounts
   ```

2. If an iCloud or Proton account is missing, the person adds it:
   - iCloud: **System Settings**, then their name, then **iCloud**, then turn on **Mail**.
   - Proton, paid plans: install Proton Mail Bridge from https://proton.me/mail/bridge, and choose **Apple Mail** under **Email clients**. The guide is at https://proton.me/support/protonmail-bridge-clients-apple-mail.

   Wait until Mail has downloaded the email.
3. Search and read:

   ```sh
   osascript -l JavaScript scripts/read_mail.js search sam@icloud.com 'newer_than:13m subject:(receipt OR invoice)'
   osascript -l JavaScript scripts/read_mail.js senders sam@icloud.com newer_than:13m
   osascript -l JavaScript scripts/read_mail.js read sam@icloud.com 4:1234 4:1250
   ```

Results come in pages of 50. Add a page number after the search to see the next page.

The script searches only subjects and senders, because Mail needs 1 to 3 seconds to open each email. So it can miss a receipt with an unclear subject. After the eight searches, always run `senders`. It counts the emails of each company. Look for companies that sell subscriptions and that the searches did not find, and search for their names.

Open up to 20 emails in one `read`. Run one command at a time, because Mail answers them in turn.

If macOS refuses with error -1743, the person allows your app in **System Settings**, **Privacy & Security**, **Automation**.

## Gmail with a connector

1. Look for a Gmail connector in the app that you run in. In Claude, it is under **Connectors**. In ChatGPT, it is under **Plugins** or **Apps**.
2. The person clicks **Connect** and signs in to Google.
3. In the permissions of the connector, block the tools that send, change or delete.

If your app has no Gmail connector but accepts MCP servers, Google has one. Send the person to https://developers.google.com/workspace/gmail/api/guides/configure-mcp-server and the part **Quick setup for personal use**. It needs a Google Cloud project, so it takes longer. Choose only the scope `gmail.readonly` if the page offers a choice. If the person needs this only once, exporting one label is quicker.

A work account may need permission from its administrator.

## Outlook with a connector

1. Look for a connector named **Microsoft 365** or **Outlook** in the app that you run in.
2. In Claude, choose **Personal account** for an address at Outlook.com, Hotmail, Live or MSN. This works on Free, Pro, Max and Ultra plans, but not on Team or Enterprise plans. Choose the work or school account for a company address. A company may have to allow it first.
3. The person signs in to Microsoft in the browser.
4. Block the tools that send, change or delete.

## An exported file

This works for every provider, and for an app that cannot run commands if the person can upload a file.

- Gmail: search for `receipt OR invoice OR subscription`, select all results, and give them a label. Then export only that label with https://takeout.google.com.
- Mail on a Mac: put the receipts in a mailbox, select it, and choose **Mailbox**, then **Export Mailbox**.
- Proton, any plan: use the Export Tool, as described on https://proton.me/support/proton-mail-export-tool. It is free, and it saves all their email in a folder.

Exported email is text in `.mbox` or `.eml` files. Search the `Subject:` and `From:` lines first, and open only the emails that look like payments. Subjects and bodies can be encoded as Base64 or quoted-printable, so decode them before you read them.

On a Mac, the person can also open `.mbox` files with **File**, then **Import Mailboxes** in Mail. Then use the script with `local` in place of the address.

## Afterwards

Help the person close what they opened:

- Mail app: they can take back the permission in **System Settings**, **Privacy & Security**, **Automation**.
- Connector: disconnect it in the settings of the app, if they do not need it for anything else.
- Export: delete the exported files. They contain their email.
