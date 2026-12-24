# Connect to a mailbox

Use this when you cannot search the person's email yet. Ask which provider they use, and give them only the steps for that one.

| Provider | Way in | Sign-in | Cost |
| --- | --- | --- | --- |
| Gmail | Connector of your app, or the Gmail MCP server of Google | Google, in the browser (OAuth) | Free |
| Outlook, Hotmail, Live, Microsoft 365 | Connector of your app | Microsoft, in the browser (OAuth) | Free |
| iCloud | `scripts/read_mail.py` | App-specific password from Apple | Free |
| Proton, paid plan | Proton Mail Bridge and `scripts/read_mail.py` | Password that Bridge shows | Part of the plan |
| Proton, any plan | Proton Mail Export Tool and `scripts/read_mail.py` | The person signs in to the tool | Free |

Apple and Proton have no connector or MCP server of their own. Others publish MCP servers for them, and those get a password to all of the person's email. Do not suggest one.

## Rules

- The person signs in, not you. Never ask for a password or a code in the chat, and do not accept one. If they paste one, tell them to change it.
- Never ask for the main password of an email account. Only the browser page of the provider, Bridge and the Export Tool may ask for it.
- Do not show, copy or save a password. The script reads it from the keychain by itself.
- Many connectors can also send and delete. Ask the person to turn those tools off, or to require approval for each use.
- If the provider lets the person limit access to one label or folder, suggest a label with only receipts.

## Gmail

1. Look for a Gmail connector in the app that you run in. In Claude, it is under **Connectors**. In ChatGPT, it is under **Plugins** or **Apps**.
2. The person clicks **Connect** and signs in to Google.
3. In the permissions of the connector, block the tools that send, change or delete.

If your app has no Gmail connector but accepts MCP servers, Google has one. Send the person to https://developers.google.com/workspace/gmail/api/guides/configure-mcp-server and the part **Quick setup for personal use**. It needs a Google Cloud project, so it takes longer. Choose only the scope `gmail.readonly` if the page offers a choice.

A work account may need permission from its administrator.

If the person needs this only once, the export of one label below is quicker than a Google Cloud project.

Google also has app passwords, but it advises against them. Do not suggest them.

## Outlook

1. Look for a connector named **Microsoft 365** or **Outlook** in the app that you run in.
2. In Claude, choose **Personal account** for an address at Outlook.com, Hotmail, Live or MSN. This works on Free, Pro, Max and Ultra plans, but not on Team or Enterprise plans. Choose the work or school account for a company address. A company may have to allow it first.
3. The person signs in to Microsoft in the browser.
4. Block the tools that send, change or delete.

Microsoft does not accept passwords from email apps any more, not even app passwords. If there is no connector, use the export below.

## iCloud

You must run on the person's computer, because the password stays there.

1. The person opens https://account.apple.com, then **Sign-In and Security**, then **App-Specific Passwords**, and generates one with the name `Subbar`. Apple asks for two-factor authentication.
2. They run this in their own terminal and paste the password when it asks. `sam` is the part of the address before `@icloud.com`.

   ```sh
   security add-generic-password -U -s subbar-import-email -a sam -w
   ```

3. You search and read:

   ```sh
   python3 -I scripts/read_mail.py --icloud sam search 'newer_than:13m subject:(receipt OR invoice)'
   python3 -I scripts/read_mail.py --icloud sam read 0:1234
   ```

If Apple refuses the sign-in, save the password again with the full address, and use the full address in the commands.

## Proton with a paid plan

You must run on the person's computer.

1. The person installs Proton Mail Bridge from https://proton.me/mail/bridge, signs in, and waits until it has downloaded their email.
2. In Bridge, they open the mailbox details. These show a user name, a password and an IMAP port. This password works only on that computer.
3. They run this in their own terminal and paste the Bridge password when it asks:

   ```sh
   security add-generic-password -U -s subbar-import-email -a sam@proton.me -w
   ```

4. You search and read. Add `--port` if Bridge shows another port than 1143:

   ```sh
   python3 -I scripts/read_mail.py --proton sam@proton.me search 'newer_than:13m subject:(receipt OR invoice)'
   ```

## Proton with any plan

1. The person downloads the Proton Mail Export Tool and follows https://proton.me/support/proton-mail-export-tool. It saves all their email in a folder.
2. You search that folder:

   ```sh
   python3 -I scripts/read_mail.py --files ~/Downloads/proton-export search 'newer_than:13m subject:(receipt OR invoice)'
   ```

## Any provider, without a connection

This also works for an app that cannot run commands, if the person can upload a file.

- In Mail on a Mac: put the receipts in a mailbox, select it, and choose **Mailbox**, then **Export Mailbox**. This makes an `.mbox` file.
- In Gmail: search for `receipt OR invoice OR subscription`, select all results, and give them a label. Then export only that label with https://takeout.google.com.

Read the result with `--files`.

## The script

`scripts/read_mail.py` needs only Python 3.9 or later. It opens folders as read-only, does not mark email as read, and has no code to send, move or delete. It understands `newer_than:`, `subject:`, `from:`, `OR` and phrases in double quotes. It returns plain text, at most 3,000 characters for each email.

On Linux, save the password with `secret-tool store --label="Subbar import" service subbar-import-email account sam@proton.me`.

## Afterwards

Help the person close what they opened:

- Connector: disconnect it in the settings of the app, if they do not need it for anything else.
- iCloud: remove the password on https://account.apple.com.
- iCloud and Proton: `security delete-generic-password -s subbar-import-email -a sam`
- Export: delete the exported folder. It contains all their email.
