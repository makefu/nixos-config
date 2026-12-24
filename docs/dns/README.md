# DNS for syntax-fehler.de

The `syntax-fehler.de` zone lives at netcup and is managed through the
netcup **legacy JSON session API** via `2configs/tools/netcup-dns.py`.
The tool is exposed as:

- `netcup-dns` on `$PATH` inside the dev shell (`nix develop` from the
  repo root), and
- `nix run .#packages.x86_64-linux.netcup-dns -- …` outside it.

Full command reference (all subcommands, API quirks, record nesting):
see `AGENTS.md` § "DNS — netcup zones". Do not duplicate it here; this
doc only covers workflow and the current state of the zone.

## Credentials

Creds come from the clan secret `lego-syntax-fehler` (env-file format,
`NETCUP_CUSTOMER_NUMBER` / `NETCUP_API_KEY` / `NETCUP_API_PASSWORD`):

```sh
umask 077
sops -d sops/secrets/lego-syntax-fehler/secret > /tmp/nc.env
netcup-dns -e /tmp/nc.env syntax-fehler.de list
shred -u /tmp/nc.env   # when done
```

NEVER use `clan secrets get lego-syntax-fehler` — it truncates values
at 50 chars and silently corrupts the API key/password.

## Workflow

1. `netcup-dns -e /tmp/nc.env syntax-fehler.de pull /tmp/zone.json` —
   backup the live zone before any change.
2. Inspect: `list` (human) or `json` (machine-readable).
3. Change single rows with `add` / `set` / `rm` — these fetch the live
   zone, apply the single change, and send one `updateDnsRecords` call
   (idempotent; every op shows its `+`/`-` diff before sending).
   Use `--dry-run` first when in doubt.
4. `push` replaces the WHOLE zone from a JSON file: rows missing from
   the file are DELETED. Never use `push` casually.

TXT values: pass them WITHOUT surrounding quotes — the netcup API adds
the quotes itself; a quoted value fails with statuscode 4013.

## Current mail records

| Hostname          | Type | Value                                                            | Owner |
|-------------------|------|------------------------------------------------------------------|-------|
| `mx`              | A    | `142.132.189.140`                                                | NEW: gum, simple-nixos-mailserver (`2configs/mail/syntax-fehler.nix`) |
| `mail`            | A    | `82.165.61.34`                                                   | OLD: IONOS server, untouched until cutover |
| `@` (apex)        | A    | `82.165.61.34`                                                   | OLD: IONOS web/mail, untouched |
| `@` (apex)        | MX   | `10 mx.syntax-fehler.de`                                        | CUT OVER 2026-12-24: inbound mail now routes to the NEW gum server |
| `@` (apex)        | TXT  | `v=spf1 mx a:mx.syntax-fehler.de -all`                           | SPF covering both servers (old via `mx`, new via `a:mx`) |
| `mail._domainkey` | TXT  | `v=DKIM1; k=rsa; p=…`                                            | NEW server's DKIM public key; published after first gum deploy (value from `/var/dkim/syntax-fehler.de.mail.txt` on gum) |
| `_dmarc`          | TXT  | `v=DMARC1; p=none; rua=mailto:dmarc-rua@syntax-fehler.de; ruf=mailto:dmarc-ruf@syntax-fehler.de; ri=86400; fo=1;` | `p=none` during the transition; tighten after cutover |

Note `default._domainkey` (the OLD server's DKIM key) also exists and
must survive mail changes.

## Cutover procedure (DONE 2026-12-24)

The apex MX was moved from `mail.syntax-fehler.de` to `mx.syntax-fehler.de`
(netcup `set @ MX mx.syntax-fehler.de --priority 10`), so inbound mail now
routes to the NEW gum server. The OLD IONOS records (`mail`/`@` A →
82.165.61.34, `default._domainkey`) are kept until the old server is fully
drained, then may be removed.

After delivery on the new server is confirmed, tighten DMARC:

```sh
netcup-dns -e /tmp/nc.env syntax-fehler.de set _dmarc TXT 'v=DMARC1; p=quarantine; rua=mailto:dmarc-rua@syntax-fehler.de; ruf=mailto:dmarc-ruf@syntax-fehler.de; ri=86400; fo=1;'
```

## Do-not-touch records

The wildcards `*.euer.syntax-fehler.de` / `*.lan.syntax-fehler.de` and
the explicit `euer` / `rss.euer` / `bibtrack.euer` / `nostr.euer` / `rad`
records belong to the mesh VPN and other services — never modify them
as part of mail changes (see `2configs/cert-relay/README.md` for the
cert side of the `*.euer` wildcard).