# Mail filtering on syntax-fehler.de

## Where filtering happens

Inbound mail for `syntax-fehler.de` is delivered by the simple-nixos-mailserver
(SNMS) on gum (`2configs/mail/syntax-fehler.nix`). Filtering runs **server-side
at LMTP delivery** via a Dovecot Sieve script — mail is filed into folders
before any client (Thunderbird, mbsync, notmuch) ever sees it.

The script lives in `2configs/mail/syntax-fehler-sieve.sieve` and is wired in
as `mailserver.accounts."makefu@syntax-fehler.de".sieveScript`. SNMS compiles
it (`sievec`) at build time and installs it as the account's *default* sieve
script; changes require a gum redeploy.

## History: Thunderbird filter migration

The filters were originally 22 rules in the old IONOS Thunderbird profile
(`~/.thunderbird/jyf58icl.default/ImapMail/syntax-fehler.de/msgFilterRules.dat`).
They were first migrated declaratively into home-manager Thunderbird
(`accounts.email.accounts.syntaxfehler.thunderbird.messageFilters` in
`2configs/home-manager/mail.nix`) and then translated 1:1 into the Sieve
script above.

Translation notes:

- TB "all addresses" (To/Cc/Bcc + sender) → Sieve `address :is
  ["From","To","Cc","Bcc"]` / `address :contains [...]`.
- TB "begins with" → `header :matches "Subject" "Abgeholt: *"`.
- TB multi-action filters (Move + Mark read) → one Sieve block with
  `fileinto` + `stop`. TB's "Mark read" has no Sieve equivalent in the
  default script (would need `imap4flags` `setflag`, which Dovecot does not
  allow in delivery-time scripts); the flags were dropped — cosmetic only.
- The two disabled spam filters (`Always Spam`, `More Spam`, TB
  `enabled="no"`) are kept **commented out** in the Sieve file for parity.
  Do not uncomment without review: they file mail addressed to legacy
  aliases into Junk.
- Filter order is preserved; each block ends with `stop` so the first match
  wins, like TB.

## Github notifications

Github notification mail (`x-original-to: github-notify@syntax-fehler.de`)
is sorted by organization into `dev/github/<org>`: `makefu`, `krebs`,
`NixOS`, `nix-community`, `Binaergewitter`, plus any other org seen in the
`Reply-To: <org>/<repo>` header (matched with `:contains "<org>/"`, no
string-comparison extension needed). Mails without a parseable org (e.g.
direct `To: github-notify@…`) fall back to `dev/github`.

Verified with `sieve-test` against real notification mail for every org
branch and the fallback.

## Editing filters

1. Edit `2configs/mail/syntax-fehler-sieve.sieve`.
2. Compile-check (requires dovecot's `sievec`, e.g. on gum):

   ```sh
   scp 2configs/mail/syntax-fehler-sieve.sieve root@gum.i:/tmp/check.sieve
   ssh root@gum.i 'sievec /tmp/check.sieve /tmp/check.svbin && echo OK'
   ```

3. Commit, then redeploy gum (`clan machines update gum --build-host
   localhost`). Sieve changes only affect **newly delivered** mail; already
   filed mail stays where it is.

## Available Sieve extensions

SNMS enables (dovecot.nix): `fileinto`, `mailbox`, `envelope`, `reject`,
`vacation`, `subaddress`, `encoded-character`, `comparator-i;ascii-numeric`,
`relational`, `regex`, `imap4flags`, `copy`, `include`, `body`, `variables`,
`environment`, `date`, `index`, `ihave`, `duplicate`, `mime`, `extracttext`,
plus global `vnd.dovecot.pipe`. The script's `require [...]` line must list
every extension it uses.

## Other sieve paths (not used today)

- **ManageSieve** (`mailserver.listeners.manageSieve.enable`, port 4190):
  runtime-managed personal scripts (`~/.dovecot.sieve`), higher priority than
  the declarative default script. Currently disabled; enabling it also needs
  the firewall port and a client (Thunderbird has no built-in ManageSieve UI).
- **imapsieve** (already active): moving mail into `Junk` / copying out of
  `Junk` triggers SNMS's report-spam/report-ham scripts, which teach rspamd.
  Nothing to configure.