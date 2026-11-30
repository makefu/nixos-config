{
  config,
  lib,
  pkgs,
  ...
}:
let
  port = 4433;
  # Geometry selector shared with the x2 server (embeddings.nix) and
  # karakeep; option declared in 3modules/embedding-profile.nix.
  profile = config.makefu.embeddings.profile;
  # Canonical browser entrypoint: the relayed-HTTPS euer FQDN. hister derives
  # wsUrl, the CSRF same-host check (config.IsSameHost) and the session
  # cookie's Secure flag from server.base_url — all single-valued — so both
  # relayed names are proxied with a rewritten Host/Origin (hermes-webapp.nix
  # pattern) instead of two base_urls.
  publicUrl = "https://search.euer.syntax-fehler.de";
  searchLocations = {
    "/" = {
      proxyPass = "http://127.0.0.1:${toString port}";
      proxyWebsockets = true; # /search upgrades to a WebSocket
      # the global recommendedProxySettings include would set
      # `proxy_set_header Host $host;` after our lines and defeat the rewrite
      recommendedProxySettings = false;
      # no semicolons inside these comments: nginx joins extraConfig lines and
      # a `;` mid-comment makes the rest of the line a directive
      extraConfig = ''
        proxy_set_header Host search.euer.syntax-fehler.de;
        proxy_set_header Origin ${publicUrl};
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        # hister has no trusted-proxy support: base_url (Secure cookie, wsUrl)
        # is static https, so the rewrite is what makes https correct.
        proxy_set_header X-Forwarded-Proto https;
      '';
    };
  };
in
{
  imports = [
    ../../cert-relay/client-euer.nix
    ../../cert-relay/client-lan.nix
  ];

  # Relayed HTTPS: 3modules/cert-relay.nix generates search.<domain> vhosts
  # (onlySSL + the relayed LE wildcard cert pushed from gum).
  # *.euer.syntax-fehler.de is a public wildcard A/AAAA to omo's euer tunnel
  # addresses, so search.euer.syntax-fehler.de is euer-members-only;
  # *.lan.syntax-fehler.de points at omo's LAN lease for LAN clients.
  makefu.cert-relay.euer.client.nginxVhosts.search = {
    locations = searchLocations;
  };
  makefu.cert-relay.lan.client.nginxVhosts.search = {
    locations = searchLocations;
  };

  sops.secrets.hister-env = {
    owner = "hister";
    mode = "0400";
  };

  services.hister = {
    enable = true;
    port = port;
    environmentFile = config.sops.secrets.hister-env.path;
    settings = {
      app.log_level = "info";
      server.address = "127.0.0.1:${toString port}";
      # Public URL behind the nginx vhosts. wsUrl, hister's CSRF same-host
      # check and the session cookie's Secure flag are derived from it; with
      # the loopback default, token-login POSTs get 403 and the search
      # WebSocket never authenticates. Canonical is the euer FQDN; the lan
      # FQDN and the plain short names are proxied with a rewritten Origin
      # (searchLocations) so the single-valued same-host check passes.
      # Browsers must log in over the HTTPS names: the Secure cookie is not
      # sent on plain http.
      server.base_url = publicUrl;
      semantic_search = {
        enable = true;
        # Embedding engine shared with karakeep: llama.cpp unit on x2
        # (2configs/home/embeddings.nix). p0/jack vLLM expose no
        # /v1/embeddings (verified 404), so embeddings stay self-hosted.
        embedding_endpoint = "http://x2.euer:8091/v1/embeddings";
      }
      // (
        if profile == "bge-small" then
          {
            embedding_model = "bge-small-en-v1.5";
            dimensions = 384;
            # Server window is 512 tokens and rejects longer inputs outright.
            # Hister chunks by whitespace-word estimate, but bge's BPE tokenizer
            # hits ~2.5 "tokens/word" on URL/code-heavy text plus hister prepends
            # a metadata header per chunk — a 224-word budget still produced
            # 530-token requests. Budget a quarter of the window; chunks that
            # still overflow are skipped by hister (WARN), not fatal.
            max_context_length = 160;
            chunk_overlap = 32;
            # One slot of ctx 512 is shared by every input in a batch
            # request: 8 chunks x ~150 tokens overflow it (HTTP 500, chunks
            # silently skipped). BERT cannot extend ctx (fixed 512 position
            # rows), so batch must stay 1; a single bge request is ms-scale.
            max_embedding_batch_size = 1;
          }
        else
          {
            # qwen3: RoPE model, server ctx 8192; Qwen3 BPE is ~1 token/word on
            # prose, so a 1500-word budget stays under the server's -b 2048
            # input limit even with hister's metadata header.
            embedding_model = "Qwen3-Embedding-0.6B";
            dimensions = 1024;
            max_context_length = 1500;
            chunk_overlap = 100;
            # On x2's 2 cores concurrent Qwen3 requests split the roofline
            # (35 tok/s / N + queue delay); serialize, and keep batches small
            # so one request stays under liteque-style client timeouts.
            max_embedding_concurrency = 1;
            max_embedding_batch_size = 2;
          }
      );
    };
  };

  # Plain HTTP short names for internal/CLI consumers that don't need TLS
  # (the karakeep importer, health probes); interactive browser logins need
  # the HTTPS FQDNs because of the Secure session cookie.
  services.nginx.virtualHosts."search.euer" = {
    serverAliases = [ "search.lan" ];
    locations = searchLocations;
  };

  # Incremental karakeep seeding (import is idempotent via --skip-existing;
  # karakeep URL is positional, both tokens come from the env-file secret:
  # HISTER__APP__ACCESS_TOKEN authenticates the destination via viper env
  # overlay, HISTER_IMPORT_KARAKEEP_TOKEN authenticates the source API).
  systemd.services.hister-karakeep-import = {
    description = "Import karakeep bookmarks into hister";
    after = [ "hister.service" ];
    requires = [ "hister.service" ];
    serviceConfig = {
      Type = "oneshot";
      User = "hister";
      Group = "hister";
      EnvironmentFile = config.sops.secrets.hister-env.path;
      ExecStart = ''
        ${lib.getExe pkgs.hister} \
          import karakeep http://keep.euer \
          -u http://127.0.0.1:${toString port} --global --skip-existing
      '';
    };
  };
  systemd.timers.hister-karakeep-import = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "5m";
      OnUnitActiveSec = "1d";
    };
  };
}
