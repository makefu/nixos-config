{ config, lib, inputs, ... }:
{
  imports = [ inputs.simple-nixos-mailserver.nixosModules.default ];

  # DNS records to manage for this server (see docs/dns/README.md):
  #   mx.syntax-fehler.de.   A     142.132.189.140
  #   syntax-fehler.de.      MX    10 mx.syntax-fehler.de   (apex, cut over 2026-12-24)
  #   syntax-fehler.de.      TXT   "v=spf1 mx a:mx.syntax-fehler.de -all"
  #   mail._domainkey.       TXT   <DKIM public key, printed on first boot>
  #   _dmarc.                TXT   "v=DMARC1; p=none; rua=mailto:dmarc-rua@syntax-fehler.de; ruf=mailto:dmarc-ruf@syntax-fehler.de; ri=86400; fo=1;"
  # The OLD IONOS records (mail./@ A -> 82.165.61.34, default._domainkey)
  # are kept until the old server is fully drained.

  sops.secrets."makefu-syntax-fehler-mail.pw" = { };

  mailserver = {
    enable = true;
    stateVersion = 5;
    fqdn = "mx.syntax-fehler.de";
    domains = [ "syntax-fehler.de" ];

    # ACME cert is provisioned by the bare nginx vhost below; SNMS reads
    # security.acme.certs."mx.syntax-fehler.de".directory/{fullchain,key}.pem
    x509.useACMEHost = "mx.syntax-fehler.de";

    accounts = {
      "makefu@syntax-fehler.de" = {
        # catch-all: every address of syntax-fehler.de that has no other
        # mailbox/alias/forward is delivered here (receiving only).
        catchAll = [ "syntax-fehler.de" ];
        # SNMS hashes this plaintext secret for Dovecot at activation
        # (passwordFile → doveadm pw; hashedPasswordFile would NOT hash).
        passwordFile = config.sops.secrets."makefu-syntax-fehler-mail.pw".path;
        # Server-side filtering at LMTP delivery, migrated from the old
        # Thunderbird profile's msgFilterRules.dat (see docs/mail/README.md).
        sieveScript = builtins.readFile ./syntax-fehler-sieve.sieve;
      };
    };

    # Addresses that must NOT fall into the catch-all mailbox but still
    # deliver somewhere: postmaster/abuse/hostmaster are SNMS-managed and
    # routed to postmaster@ automatically; nothing else needed yet.
  };

  services.nginx = {
    enable = lib.mkDefault true;
    virtualHosts."mx.syntax-fehler.de" = {
      enableACME = true;
      forceSSL = true;
    };
  };
}