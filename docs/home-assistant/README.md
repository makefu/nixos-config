# Home Assistant on omo

Documentation for the Home Assistant instance ("HA"): where it runs, how to
reach and edit it, where its files live, how the container is wired, and how
the `ha-mcp` MCP server is used.

Related docs:

- [`../../machines/omo/benchmark.md`](../../machines/omo/benchmark.md) —
  audio.cpp speech stack (STT/TTS models, Vulkan benchmarks) that HA consumes
  via the Wyoming bridges.
- [`../../2configs/tts/audiocpp.nix`](../../2configs/tts/audiocpp.nix) —
  the audio.cpp server + wyoming TTS/ASR bridges module.
- [`../../2configs/home/ham/container.nix`](../../2configs/home/ham/container.nix)
  — the NixOS container definition (source of truth for the network layout).

## Where it runs

HA runs on **omo**, inside a NixOS container named `hass`
(`container@hass.service`), which itself runs the upstream
`homeassistant/home-assistant:latest` image via **nested podman**. Currently
**HA 2026.10.1**.

Two nesting levels, both intentional:

1. **NixOS container `hass`** (`2configs/home/ham/container.nix`): gives HA
   its own MAC + DHCP lease so it is a real device on the LAN (clean
   mDNS/discovery, stable router reservation independent of omo). Its veth is
   enslaved to omo's LAN bridge `br0`.
2. **Podman container `hass` inside it** (`virtualisation.oci-containers`):
   runs the upstream HA image so the hand-managed config tree survives nix
   rebuilds verbatim. `--network=host` inside the nspawn container = HA binds
   directly on the container's LAN IP.

An **nginx** runs inside the nspawn container and proxies `hass.lan` →
`localhost:8123`, so `hass.lan` resolves to the container's own IP. omo no
longer proxies HA (the old `2configs/home/ham/nginx.nix` host-level proxy is
not imported by omo anymore; `container.nix` carries its own nginx).

| | |
|---|---|
| Host | omo (`192.168.111.11` = `omo.lan`, tinc `10.243.0.213`) |
| HA LAN IP | `192.168.111.41` = `hass.lan` (DHCP, MAC `02:00:00:CA:FE:02`) |
| HA euer IP | `172.27.70.8` = `hass.euer` (ULA `fd42:e1e0::8`, wireguard peer of gum) |
| URLs | `http://hass.lan/` (nginx :80), `http://hass.lan:8123/` (HA direct), `http://hass.euer/` (euer) |
| Aliases | `hass.lan`, `hass.euer`, `ha`, `ha.lan`, `hass.omo.w`, `hass.omo.r` |
| Version | `homeassistant/home-assistant:latest` → 2026.10.1 at time of writing |

The euer peer entry lives in
[`2configs/wireguard/euer/common.nix`](../../2configs/wireguard/euer/common.nix)
(`hass = { ula = "fd42:e1e0::8"; ipv4 = "172.27.70.8"; … }`); the private key
is the clan secret `hass-euer-wg.key`, decrypted on the omo host and
bind-mounted into the container at `/run/euer-wg.key` (the container has no
sops-nix).

## Where the files live

The whole config/state tree is one directory on omo's storage pool, bind-mounted
into both container levels as `/config`:

```
/media/silent/db/hass/          # host path = container /config
├── configuration.yaml          # main config (hand-edited, 674 lines)
├── automations.yaml            # UI automations (included by configuration.yaml)
├── scenes.yaml, scripts.yaml   # UI scenes/scripts (included)
├── intent_script.yml, scrape.yaml
├── secrets.yaml                # HA secrets (weather keys etc.)
├── known_devices.yaml
├── home-assistant.log, home-assistant.log.1, .fault
├── home-assistant_v2.db        # recorder history
├── .storage/                   # UI-managed state (JSON per store)
│   ├── core.config_entries     #   config entries (integrations)
│   ├── core.entity_registry    #   entity registry
│   ├── core.device_registry    #   device registry
│   ├── core.area_registry, core.floor_registry, core.category_registry
│   ├── assist_pipeline.pipelines
│   └── auth, auth_provider.*, backup, …
├── tts/                        # TTS audio cache (*.mp3 per message+engine)
├── custom_components/          # HACS-installed integrations
├── deps/
├── blueprints/
├── cam/
└── *.bak.*                     # manual backups (keep them)
```

Split of responsibilities:

- **`configuration.yaml`** — hand-edited YAML: calendars, sensors, templates,
  mqtt, recorder, `!include`s of the UI yaml files, and the `tts:` block
  (currently only `google_translate`; see below). Edited via SSH + editor, or
  through ha-mcp's `ha_config_set_yaml` / `ha_write_file`.
- **`.storage/`** — everything the UI creates: config entries, entity/device/
  area registries, pipelines. Do **not** hand-edit while HA runs; HA rewrites
  these files. Use the UI or ha-mcp instead.
- **`automations.yaml` / `scenes.yaml` / `scripts.yaml`** — UI-managed but
  plain YAML, `!include`d from `configuration.yaml`. Safe to edit by hand;
  HA reloads on change (or restart).
- **`tts/`** — generated audio cache; safe to delete (regenerated on demand).

There is **no** `packages/` split; `configuration.yaml` is the single entry
point plus its `!include`s.

## How to edit it

Preferred order:

1. **HA UI** (http://hass.lan/) for anything it covers — integrations,
   automations, scenes, dashboards. State lands in `.storage/` or the yaml
   includes automatically.
2. **ha-mcp** (MCP tools, see below) for programmatic edits — the same
   config-flow / yaml surfaces the UI uses.
3. **SSH + editor** for `configuration.yaml` and the yaml includes:

   ```sh
   ssh root@omo.lan            # or: ssh omo (via gum proxy, ~/.ssh/config)
   vi /media/silent/db/hass/configuration.yaml
   ```

   Then restart HA to pick up `configuration.yaml` changes:

   ```sh
   ssh root@omo.lan "podman restart hass"
   ```

   (UI-managed files reload without restart; `configuration.yaml` needs one.)

Backups: the tree has seen manual `.bak.*` snapshots; HA also has
auto-backups (`.storage/backup`, `ha_manage_backup`). Before bulk edits,
copy the file.

### The `tts:` block

`configuration.yaml` ends with:

```yaml
tts:
- language: de
  platform: google_translate
  service_name: google_say
  time_memory: 57600
```

That is the **fallback** TTS engine. The audio.cpp engines are *not* here —
they are Wyoming config entries (see below), which is why `tts.google_say`
exists alongside `tts.wyoming_audio_cpp_tts`.

## The speech stack (audio.cpp / Wyoming)

HA consumes the audio.cpp speech stack on omo (host services, not in the
container) via the **Wyoming** integration:

| Service | Unit on omo | Port | HA entity |
|---|---|---|---|
| audio.cpp HTTP server | `audiocpp-server.service` | `127.0.0.1:8080` | — |
| Wyoming TTS bridge | `wyoming-audiocpp.service` | `0.0.0.0:10202` | `tts.wyoming_audio_cpp_tts` |
| Wyoming ASR bridge | `wyoming-audiocpp-asr.service` | `0.0.0.0:10203` | `stt.wyoming_audio_cpp_asr` |

The bridges run on the **omo host** (DynamicUser services from
`2configs/tts/audiocpp.nix`), firewall-exposed to the euer interface only.
The HA container reaches them over euer at `172.27.70.2` (omo's euer IP):

- wyoming TTS entry → `172.27.70.2:10202`
- wyoming ASR entry → `172.27.70.2:10203`

TTS voices advertised by the bridge (one per audio.cpp model):
`kitten`, `phonon`, `qwen3-tts`, `supertonic`, `voxtral`. The production
German voice is **`supertonic`** (voice_id `M1`, set in
`machines/omo/config.nix` → `services.audiocpp.models.supertonic`).

ASR model: `parakeet` (language `de`).

These are **config entries** (`.storage/core.config_entries`), created via
the UI or ha-mcp — they are *not* in `configuration.yaml`. Current entries:

| Title | Domain | Host:port | State |
|---|---|---|---|
| `Wyoming Audio.cpp - tts` | wyoming | `172.27.70.2:10202` | loaded |
| `Wyoming Audio.cpp - asr` | wyoming | `172.27.70.2:10203` | loaded |

(The old `neutts` wyoming entry was removed 2026-12-23 when the neutts TTS
server was replaced by audio.cpp; `2configs/tts/neutts.nix` is commented out
in `machines/omo/config.nix`.)

Benchmarks + model matrix: [`machines/omo/benchmark.md`](../../machines/omo/benchmark.md).

## Handling the container

From omo (ssh `root@omo.lan`):

```sh
# nspawn container (outer): owns the LAN presence
systemctl status container@hass
nixos-container start|stop|restart hass
nixos-container login hass          # shell inside the nspawn container

# podman container (inner): runs HA itself. The hermes-agent module enables
# omo's host-level podman, and the nested podman containers surface in the
# host's podman store, so `podman` works directly from the omo host:
podman ps                            # names: hass, hermes-agent, changedetection-io-webdriver
podman logs -f hass
podman restart hass
podman exec -it hass bash            # shell inside the HA container
podman exec hass python3 …           # run python inside HA's env
```

Notes:

- `podman` works directly from the omo host: omo's host-level podman (from
  `2configs/virtualisation/podman.nix`) shares its store with the nested
  containers, so `podman ps`/`podman restart hass` from the host reach the
  HA container. `nixos-container login hass` drops you into the nspawn
  container's own shell (where podman also runs).
- The `vb-hass` veth teardown quirk: a hung podman/fuse-overlayfs teardown can
  leave `vb-hass` behind and the next start fails with
  `File exists` → `start-limit-hit`. `container.nix` works around it with an
  unconditional `ip link del vb-hass` in `container@hass` preStart.
- `system.stateVersion = "24.05"` inside the container; the nspawn container
  is rebuilt by `clan machines update omo` (build on localhost — omo is the
  slow remote builder).
- Firewall: the container trusts `eth0` wholesale (`trustedInterfaces`)
  because LAN discovery (Sonos SSDP/mDNS, esphome, wled, ipp, dlna) needs
  multicast + unicast replies that per-port rules cannot match. Ports 80 and
  8123 are also opened explicitly for euer reachability.

### Rebuilding / deploying

```sh
# from the repo root (dev shell):
clan machines update omo --build-host localhost
```

`container.nix` changes (network, mounts, image) take effect on the next
deploy; `configuration.yaml` / `.storage` edits do not (they live on
`/media/silent/db/hass`, outside the nix store).

## Using the MCP (ha-mcp)

The `ha-mcp` MCP server (nixpkgs package, v9.1.0) is wired into the **hermes
agent** on omo (`2configs/home/llm/agent.nix`):

```nix
mcpServers.ha-mcp = {
  command = "${pkgs.ha-mcp}/bin/ha-mcp";
  env = {
    HOMEASSISTANT_URL = "http://hass.lan:8123";
    HOMEASSISTANT_TOKEN = "${HA_TOKEN}";   # from sops secret hermes-env
  };
  timeout = 120;
};
```

- The hermes agent runs as its **own podman container** (`hermes-agent`,
  ubuntu:24.04) on omo, with `--network=host` on the nspawn host netns, so it
  reaches HA via `hass.lan`.
- `HA_TOKEN` is a HA long-lived access token stored in the clan secret
  `hermes-env` (`sops/secrets/hermes-env/secret`); hermes interpolates it
  from `$HERMES_HOME/.env` at config load so it never lands in the nix store.
  Rotate via `clan secrets set --machine omo --user makefu hermes-env` +
  restart (`restartUnits = [ "hermes-agent.service" ]`).
- ha-mcp exposes ~140 `ha_*` tools: `ha_get_state`, `ha_call_service`,
  `ha_set_integration`, `ha_config_set_automation`, `ha_config_set_yaml`,
  `ha_get_logs`, `ha_search`, … The full list is cached at
  `/home/hermes/.ha-mcp/tool_metadata.json` inside the hermes container.
- The agent's persona (`SOUL.md`, `2configs/home/llm/soul.md`) tells it to
  use the ha-mcp tools for lights, scenes, status and automations.

### Talking to HA without the agent

For direct scripting (as done during the audio.cpp bring-up), use HA's REST
API from inside the HA container with a long-lived token:

```sh
TOK=$(cat /home/makefu/nixos-config/.ha-token | tr -d '\n')   # local copy of the token
ssh root@omo.lan "podman exec -e HATOKEN=$TOK hass python3 - <<'EOF'
import json, os, urllib.request
tok = os.environ["HATOKEN"]
hdr = {"Authorization": "Bearer " + tok, "Content-Type": "application/json"}
req = urllib.request.Request("http://127.0.0.1:8123/api/states", headers=hdr)
d = json.load(urllib.request.urlopen(req, timeout=10))
print([(s["entity_id"], s["state"]) for s in d if s["entity_id"].startswith("tts.")])
EOF"
```

Useful REST endpoints (all under `/api/`):

- `GET /states` — all entity states.
- `GET /config/config_entries/entry` — config entries.
- `POST /config/config_entries/flow` + `POST /config/config_entries/flow/{id}`
  — drive a config flow (this is how the wyoming entries were added; the UI
  uses the same endpoints).
- `DELETE /config/config_entries/entry/{id}` — remove an entry.
- `POST /services/{domain}/{service}` — call a service.
- `GET /services` — service list + schemas.

Config-flow example (adding a wyoming TTS entry):

```sh
# start flow
curl -s -H "Authorization: Bearer $TOK" -H 'Content-Type: application/json' \
  -d '{"handler":"wyoming"}' http://127.0.0.1:8123/api/config/config_entries/flow
# -> {"type":"form","flow_id":"…","data_schema":[{"name":"host",…},{"name":"port",…}]}
# submit
curl -s -H "Authorization: Bearer $TOK" -H 'Content-Type: application/json' \
  -d '{"host":"172.27.70.2","port":10202}' \
  http://127.0.0.1:8123/api/config/config_entries/flow/<flow_id>
# -> {"type":"create_entry", …}
```

Note: the **websocket** API does *not* expose `config_entries/flow` on this
HA version (returns `unknown_command`); the REST endpoints above are the way.

## Quick reference

```sh
ssh root@omo.lan                                  # omo host
podman ps                                         # containers (host-level podman sees them)
systemctl status container@hass wyoming-audiocpp wyoming-audiocpp-asr audiocpp-server
vi /media/silent/db/hass/configuration.yaml       # edit HA config
podman restart hass                               # apply configuration.yaml
tail -f /media/silent/db/hass/home-assistant.log  # logs
```

Browser: http://hass.lan/ (LAN) or http://hass.euer/ (euer/wireguard).