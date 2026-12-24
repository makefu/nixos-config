{ config, pkgs, ... }:
let
  # SMTP credential for the OLD syntax-fehler.de server (IONOS), stored as
  # clan/sops secret `x-syntax-fehler-mail.pw` (machine x, user makefu).
  # Never lands in the nix store; msmtp/mbsync/TB read it from /run/secrets.
  # The dotted secret name must be ONE quoted attr (sops.secrets splits on
  # nothing; `"a.b"` is a single key, `a.b` would be a nested attrpath).
  passwordFile = config.sops.secrets."x-syntax-fehler-mail.pw".path;

  # GNU mailutils `mail` pipes the full message (incl. To/Subject headers)
  # to the `sendmail` program but does NOT pass recipients on argv, so plain
  # msmtp errors with "no recipients found". `-t` makes msmtp read the
  # recipients from the message headers. Distinct name avoids colliding with
  # msmtp's own bin/sendmail in the home profile.
  mailSendmail = pkgs.writeShellScriptBin "msmtp-sendmail" ''
    exec ${pkgs.msmtp}/bin/msmtp -t "$@"
  '';
in
{
  sops.secrets."x-syntax-fehler-mail.pw" = {
    owner = "makefu";
    mode = "0400";
  };

  # Password for the NEW mx.syntax-fehler.de server (SNMS on gum), created
  # via `clan secrets set`; also consumed by Thunderbird's account below.
  sops.secrets."makefu-syntax-fehler-mail.pw" = {
    owner = "makefu";
    mode = "0400";
  };

  home-manager.users.makefu = {
    home.packages = with pkgs; [
      mailutils
      mailSendmail
      (pkgs.writers.writeDashBin "mailsync" ''
        ${imapfilter}/bin/imapfilter -t /etc/ssl/certs/ca-bundle.crt  \
          && ${isync}/bin/mbsync -a  \
          && ${libnotify}/bin/notify-send -t 1000000 -u critical 'Mail sync finished'

      ''
      )
    ];

    # Route mailutils `mail` through the msmtp -t wrapper so
    #   echo hello | mail -s "test mail" me@syntax-fehler.de
    # delivers via the configured account.
    home.file.".mailrc".text = ''
      set sendmail="${mailSendmail}/bin/msmtp-sendmail"
    '';

    programs.mbsync.enable = true;
    programs.msmtp.enable = true;
    accounts.email.maildirBasePath =  "/home/makefu/Mail";
    accounts.email.certificatesFile = "/etc/ssl/certs/ca-certificates.crt";
    accounts.email.accounts.syntaxfehler = {
      address = "felix.richter@syntax-fehler.de";
      userName = "Felix.Richter@syntax-fehler.de";
      imap = {
        host = "syntax-fehler.de";
        # Parity with the old profile: STARTTLS on 143 (socketType 2).
        # IONOS advertises STARTTLS on 143; the old TB profile used
        # exactly this. Explicit port so the TB module does not default
        # to 143 with implicit TLS (which broke login).
        port = 143;
        tls = {
          enable = true;
          useStartTls = true;
        };
      };
      mbsync = {
        enable = true;
        create = "both";
        remove = "both";
        expunge = "both";
        patterns = [ "*" "!INBOX.Sent*"];
      };
      smtp = {
        host = "syntax-fehler.de";
        port = 25;
        tls = {
          enable = true;
          useStartTls = true;
        };
      };
      folders = {
        sent = "Sent";
        trash = "Trash";
        inbox = "INBOX";
        drafts = "Drafts";
      };
      msmtp = {
        enable = true;
        # upstream submission cert fails the default check; the original
        # ~/.msmtprc disabled it, keep parity.
        extraConfig.tls_certcheck = "off";
      };
      notmuch.enable = true;
      offlineimap = {
        enable = true;
        postSyncHookCommand = "notmuch new";
        extraConfig.remote = {
          auth_mechanisms = "LOGIN";
          tls_level = "tls_secure";
          ssl_version = "tls1_2";
          holdconnectionopen = true;
          idlefolders = "['INBOX']";
        };
      };
      primary = true;
      realName = "Felix Richter";
      passwordCommand = "cat ${passwordFile}";
      thunderbird = {
        enable = true;
        settings = id: {
          "mail.identity.id_${id}.archive_folder" =
            "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Archives";
          "mail.identity.id_${id}.draft_folder" =
            "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Drafts";
          "mail.identity.id_${id}.fcc_folder" =
            "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Sent";
          "mail.identity.id_${id}.attachPgpKey" = true;
          "mail.identity.id_${id}.autoEncryptDrafts" = true;
        };
        messageFilters = [
          {
            name = "BGT";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Infos/BGT";
            condition = "AND (to,is,talk-ml@binaergewitter.de)";
          }
          {
            name = "Reisen Preise";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Reisen/prices";
            condition = "AND (to,is,airhint.com@syntax-fehler.de)";
          }
          # google-groups: two actions, split into two same-name filters
          {
            name = "google-groups";
            enabled = false;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Junk/groups";
            condition = "OR (\\\"x-google-group-id\\\",contains,1) OR (\\\"x-google-group-id\\\",contains,2) OR (\\\"x-google-group-id\\\",contains,3) OR (\\\"x-google-group-id\\\",contains,4) OR (\\\"x-google-group-id\\\",contains,5) OR (\\\"x-google-group-id\\\",contains,6) OR (\\\"x-google-group-id\\\",contains,7) OR (\\\"x-google-group-id\\\",contains,8) OR (\\\"x-google-group-id\\\",contains,9) OR (\\\"x-google-group-id\\\",contains,0)";
          }
          {
            name = "google-groups";
            enabled = false;
            type = "17";
            action = "Mark read";
            condition = "OR (\\\"x-google-group-id\\\",contains,1) OR (\\\"x-google-group-id\\\",contains,2) OR (\\\"x-google-group-id\\\",contains,3) OR (\\\"x-google-group-id\\\",contains,4) OR (\\\"x-google-group-id\\\",contains,5) OR (\\\"x-google-group-id\\\",contains,6) OR (\\\"x-google-group-id\\\",contains,7) OR (\\\"x-google-group-id\\\",contains,8) OR (\\\"x-google-group-id\\\",contains,9) OR (\\\"x-google-group-id\\\",contains,0)";
          }
          # Deal-Alarm: two actions, split
          {
            name = "Subject contains: Deal-Alarm";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Einkaufen/Werbung";
            condition = "AND (subject,contains,Deal-Alarm) AND (from,contains,nicht-antworten@mydealz.de)";
          }
          {
            name = "Subject contains: Deal-Alarm";
            enabled = true;
            type = "17";
            action = "Mark read";
            condition = "AND (subject,contains,Deal-Alarm) AND (from,contains,nicht-antworten@mydealz.de)";
          }
          {
            name = "Misa";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Misa";
            condition = "AND (from,is,melissa.tiono@googlemail.com)";
          }
          {
            name = "Paketankündigungen und Zustellungen";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Einkaufen/Zustellung";
            condition = "OR (from,contains,noreply@paketankuendigung.myhermes.de) OR (subject,contains,: delivery confirmed) OR (subject,contains,has been signed for) OR (subject,contains,Your package is ready to pick up) OR (subject,contains,BESTELLUNG ZUGESTELLT) OR (subject,contains,Ihre DHL Sendung kommt bald) OR (subject,contains,has shipped) OR (subject,contains,: at local delivery company) OR (subject,contains,Ihr DHL Paket kommt heute) OR (subject,contains,Ihr DHL Paket wird gleich zugestellt) OR (subject,contains,: delivery update) OR (subject,contains,: out for delivery) OR (subject,contains,: cleared customs) OR (subject,contains,Ihr DHL Paket kommt bald) OR (subject,contains,Erinnerung: Holen Sie Ihr Paket bei Amazon Hub Locker) OR (subject,begins with,Abgeholt: ) OR (from,contains,NoReply.ODD@dhl.com)";
          }
          {
            name = "To is: e-wie-einfach@syntax-fehler.de";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Wohnen";
            condition = "AND (to,is,e-wie-einfach@syntax-fehler.de)";
          }
          # Mailing List Memberships: two actions, split
          {
            name = "Mailing List Memberships";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Infos";
            condition = "AND (subject,contains,mailing list memberships reminder)";
          }
          {
            name = "Mailing List Memberships";
            enabled = true;
            type = "17";
            action = "Mark read";
            condition = "AND (subject,contains,mailing list memberships reminder)";
          }
          {
            name = "games";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Infos/Games";
            condition = "AND (all addresses,contains,steam@syntax-fehler.de)";
          }
          {
            name = "Finanzen";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/wichtig/Finanzen";
            condition = "OR (to,is,bmwbank@syntax-fehler.de) OR (to,is,bmwbank.de@syntax-fehler.de) OR (to,is,scalable.capital@syntax-fehler.de) OR (to,is,liberapay.com@syntax-fehler.de) OR (to,is,scalable.capital@syntax-fehler.de) OR (to,is,stripe.com@syntax-fehler.de) OR (to,is,quirion.de@syntax-fehler.de) OR (to,is,diebayerische.de@syntax-fehler.de) OR (to,is,kabelbw.de@syntax-fehler.de)";
          }
          {
            name = "EInkaufen Werbung";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Einkaufen/Werbung";
            condition = "OR (to,contains,stickermule-misa@syntax-fehler.de) OR (subject,contains,: how did it go?) OR (from,contains,official@anycubic.com)";
          }
          {
            name = "Einkaufen Messages";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Einkaufen/Messages";
            condition = "OR (to,contains,ebay-kleinanzeigen.de@syntax-fehler.de) OR (subject,contains,:how did it go?)";
          }
          {
            name = "Shack";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Shack";
            condition = "OR (all addresses,contains,mitglieder@lists.shackspace.de) OR (all addresses,contains,mitglieder@shackspace.de) OR (all addresses,contains,key@lists.shackspace.de) OR (all addresses,contains,key@shackspace.de) OR (all addresses,contains,public@lists.shackspace.de) OR (all addresses,contains,public@shackspace.de)";
          }
          {
            name = "Reisen";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Reisen";
            condition = "AND (to,is,vvs.de@syntax-fehler.de) AND (to,is,bahn.de@syntax-fehler.de)";
          }
          # To is: dmarc-rua: two actions, split
          {
            name = "To is: dmarc-rua@syntax-fehler.de";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Infos/DMARC";
            condition = "AND (to,is,dmarc-rua@syntax-fehler.de)";
          }
          {
            name = "To is: dmarc-rua@syntax-fehler.de";
            enabled = true;
            type = "17";
            action = "Mark read";
            condition = "AND (to,is,dmarc-rua@syntax-fehler.de)";
          }
          {
            name = "To is: talk-ml@lists.binaergewitter.de";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Infos/BGT";
            condition = "AND (to,is,talk-ml@lists.binaergewitter.de)";
          }
          {
            name = "To is: tz-announce@syntax-fehler.de";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Infos/tz-announce";
            condition = "AND (to,is,tz-announce@syntax-fehler.de)";
          }
          {
            name = "Social Work";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Infos/Social";
            condition = "AND (to,is,linkedin@syntax-fehler.de)";
          }
          {
            name = "Einkaufen";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Einkaufen";
            condition = "OR (to,is,banggood.com@syntax-fehler.de) OR (to,is,aliexpress.com@syntax-fehler.de) OR (to,is,thalia.de@syntax-fehler.de) OR (to,is,ebay.de@syntax-fehler.de) OR (all addresses,contains,bambulab.com@syntax-fehler.de) OR (to,is,amazon@syntax-fehler.de) OR (to,is,epicgames.com@syntax-fehler.de) OR (to,is,paypal.de@syntax-fehler.de) OR (to,is,dhl.de@syntax-fehler.de) OR (to,is,saturn.de@syntax-fehler.de) OR (to,is,lidl.de@syntax-fehler.de) OR (to,is,mi.com@syntax-fehler.de)";
          }
          {
            name = "Github";
            enabled = true;
            type = "17";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Infos/Github";
            condition = "AND (\\\"x-original-to\\\",contains,github-notify@syntax-fehler.de)";
          }
          # Always Spam: three actions, split (order preserved: Move, JunkScore, Mark read)
          {
            name = "Always Spam";
            enabled = false;
            type = "48";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Junk";
            condition = "OR (to,is,adobe.com@syntax-fehler.de) OR (to,is,silkroad@syntax-fehler.de) OR (to,is,bit.ly@syntax-fehler.de) OR (to,is,rockstar@syntax-fehler.de) OR (to,is,quin@syntax-fehler.de) OR (to,is,felixrichter@syntax-fehler.de) OR (to,is,remida.at@syntax-fehler.de) OR (to,is,ps3hax.net@syntax-fehler.de) OR (\\\"x-original-to\\\",contains,zomgpop.lolwut.com@syntax-fehler.de) OR (\\\"x-original-to\\\",contains,godlike1@syntax-fehler.de) OR (\\\"x-original-to\\\",contains,godlike11@syntax-fehler.de) OR (\\\"x-original-to\\\",contains,godlike@syntax-fehler.de) OR (\\\"x-original-to\\\",contains,upspin@syntax-fehler.de) OR (to,is,tes@syntax-fehler.de) OR (all addresses,contains,aidsballs.niggertits@syntax-fehler.de) OR (all addresses,contains,rappelz@syntax-fehler.de) OR (all addresses,contains,gpotato@syntax-fehler.de) OR (all addresses,contains,neopets@syntax-fehler.de)";
          }
          {
            name = "Always Spam";
            enabled = false;
            type = "48";
            action = "JunkScore";
            actionValue = "100";
            condition = "OR (to,is,adobe.com@syntax-fehler.de) OR (to,is,silkroad@syntax-fehler.de) OR (to,is,bit.ly@syntax-fehler.de) OR (to,is,rockstar@syntax-fehler.de) OR (to,is,quin@syntax-fehler.de) OR (to,is,felixrichter@syntax-fehler.de) OR (to,is,remida.at@syntax-fehler.de) OR (to,is,ps3hax.net@syntax-fehler.de) OR (\\\"x-original-to\\\",contains,zomgpop.lolwut.com@syntax-fehler.de) OR (\\\"x-original-to\\\",contains,godlike1@syntax-fehler.de) OR (\\\"x-original-to\\\",contains,godlike11@syntax-fehler.de) OR (\\\"x-original-to\\\",contains,godlike@syntax-fehler.de) OR (\\\"x-original-to\\\",contains,upspin@syntax-fehler.de) OR (to,is,tes@syntax-fehler.de) OR (all addresses,contains,aidsballs.niggertits@syntax-fehler.de) OR (all addresses,contains,rappelz@syntax-fehler.de) OR (all addresses,contains,gpotato@syntax-fehler.de) OR (all addresses,contains,neopets@syntax-fehler.de)";
          }
          {
            name = "Always Spam";
            enabled = false;
            type = "48";
            action = "Mark read";
            condition = "OR (to,is,adobe.com@syntax-fehler.de) OR (to,is,silkroad@syntax-fehler.de) OR (to,is,bit.ly@syntax-fehler.de) OR (to,is,rockstar@syntax-fehler.de) OR (to,is,quin@syntax-fehler.de) OR (to,is,felixrichter@syntax-fehler.de) OR (to,is,remida.at@syntax-fehler.de) OR (to,is,ps3hax.net@syntax-fehler.de) OR (\\\"x-original-to\\\",contains,zomgpop.lolwut.com@syntax-fehler.de) OR (\\\"x-original-to\\\",contains,godlike1@syntax-fehler.de) OR (\\\"x-original-to\\\",contains,godlike11@syntax-fehler.de) OR (\\\"x-original-to\\\",contains,godlike@syntax-fehler.de) OR (\\\"x-original-to\\\",contains,upspin@syntax-fehler.de) OR (to,is,tes@syntax-fehler.de) OR (all addresses,contains,aidsballs.niggertits@syntax-fehler.de) OR (all addresses,contains,rappelz@syntax-fehler.de) OR (all addresses,contains,gpotato@syntax-fehler.de) OR (all addresses,contains,neopets@syntax-fehler.de)";
          }
          # More Spam: three actions, split (order preserved: JunkScore, Move, Mark read)
          {
            name = "More Spam";
            enabled = false;
            type = "48";
            action = "JunkScore";
            actionValue = "100";
            condition = "OR (all addresses,is,neopets@syntax-fehler.de) OR (all addresses,is,bit.ly@syntax-fehler.de) OR (all addresses,is,silkroad@syntax-fehler.de) OR (all addresses,is,githubohnoyoudont@syntax-fehler.de) OR (all addresses,is,superbob@syntax-fehler.de) OR (all addresses,is,tes@syntax-fehler.de) OR (all addresses,is,tumblr.com@syntax-fehler.de) OR (all addresses,is,ps3hax.net@syntax-fehler.de)";
          }
          {
            name = "More Spam";
            enabled = false;
            type = "48";
            action = "Move to folder";
            actionValue = "imap://felix.richter%40syntax-fehler.de@syntax-fehler.de/INBOX/Junk";
            condition = "OR (all addresses,is,neopets@syntax-fehler.de) OR (all addresses,is,bit.ly@syntax-fehler.de) OR (all addresses,is,silkroad@syntax-fehler.de) OR (all addresses,is,githubohnoyoudont@syntax-fehler.de) OR (all addresses,is,superbob@syntax-fehler.de) OR (all addresses,is,tes@syntax-fehler.de) OR (all addresses,is,tumblr.com@syntax-fehler.de) OR (all addresses,is,ps3hax.net@syntax-fehler.de)";
          }
          {
            name = "More Spam";
            enabled = false;
            type = "48";
            action = "Mark read";
            condition = "OR (all addresses,is,neopets@syntax-fehler.de) OR (all addresses,is,bit.ly@syntax-fehler.de) OR (all addresses,is,silkroad@syntax-fehler.de) OR (all addresses,is,githubohnoyoudont@syntax-fehler.de) OR (all addresses,is,superbob@syntax-fehler.de) OR (all addresses,is,tes@syntax-fehler.de) OR (all addresses,is,tumblr.com@syntax-fehler.de) OR (all addresses,is,ps3hax.net@syntax-fehler.de)";
          }
        ];
      };
    };

    # New mx.syntax-fehler.de account (SNMS on gum). No offlineimap here:
    # the old account keeps the only offlineimap, and two offlineimap
    # instances would fight over the same notmuch db.
    accounts.email.accounts.syntaxfehler-mx = {
      address = "makefu@syntax-fehler.de";
      userName = "makefu@syntax-fehler.de";
      realName = "Felix Richter";
      primary = false;
      imap = {
        host = "mx.syntax-fehler.de";
        port = 993;
        tls.enable = true;
      };
      smtp = {
        host = "mx.syntax-fehler.de";
        port = 465;
        tls.enable = true;
      };
      folders = {
        inbox = "INBOX";
        sent = "Sent";
        trash = "Trash";
        drafts = "Drafts";
      };
      passwordCommand = "cat '${config.sops.secrets."makefu-syntax-fehler-mail.pw".path}'";
      mbsync = {
        enable = true;
        create = "both";
        remove = "both";
        expunge = "both";
      };
      notmuch.enable = true;
      thunderbird.enable = true;
    };
    programs.offlineimap.enable = true;
    programs.offlineimap.extraConfig = {
      mbnames = {
        filename = "~/.mutt/muttrc.mailboxes";
        header = "'mailboxes '";
        peritem = "'+%(accountname)s/%(foldername)s'";
        sep = "' '";
        footer = "'\\n'";
      };
      general = {
        ui = "TTY.TTYUI";
      };
    };
  };
}
