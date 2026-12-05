# Sendspin ALSA Add-on for Home Assistant

A Home Assistant add-on that runs a [Sendspin](https://www.sendspin-audio.com) audio player daemon, so any USB / built-in audio device attached to your Home Assistant host can join Music Assistant's synchronized multi-room playback.

> Sendspin is the native sync protocol of [Music Assistant](https://music-assistant.io). It provides sample-accurate playback across all connected clients, similar to Snapcast but built into MA out of the box. See the [Sendspin spec](https://github.com/Sendspin/spec) for protocol details.

## Why this add-on?

Music Assistant ships a Sendspin server but no out-of-the-box client for ALSA / USB audio output on Home Assistant OS. The official `sendspin-cli` daemon works on Linux but isn't packaged as an add-on. This bridges that gap.

## Installation

1. In Home Assistant, go to **Settings → Add-ons → Add-on Store**.
2. Click **⋮ → Repositories** and add:

   ```
   https://github.com/firstchair/ha-addon-sendspin-alsa
   ```

3. Find **Sendspin ALSA Player** in the store, install, and start.
4. The new player will appear automatically in Music Assistant via mDNS.

## Configuration

| Option | Description |
|---|---|
| `name` | Friendly name shown in Music Assistant |
| `client_id` | Ignored since 0.2.0. Sendspin 9 derives the client ID from a generated identity, stored in the add-on's `/data`. |
| `audio_device` | ALSA / PulseAudio device name. Leave empty for default. |
| `audio_format` | Preferred format. Sendspin in MA is 16-bit-only for now, so `flac:48000:16:2` is the sweet spot. |
| `static_delay_ms` | Starting delay in milliseconds (positive = this player plays later). Music Assistant can also set the delay (Sendspin Sync); that value is kept across restarts. Change this option only to override it. |
| `server_url` | Optional explicit MA URL (e.g. `ws://192.168.1.100:8927/sendspin`). Leave empty for mDNS auto-discovery. |
| `log_level` | `DEBUG`, `INFO`, `WARNING`, `ERROR`, `CRITICAL` |

## Updates

The workflow `.github/workflows/update-sendspin.yaml` checks PyPI every day for a new `sendspin` release. It builds the add-on on the same base image as Home Assistant and runs a smoke test (start script, identity, delay setting).

- **Minor or patch release** (same major version): committed to `main` with a new patch version of the add-on. Home Assistant then offers the update.
- **Major release**: pushed to a branch `update/sendspin-<version>` and opened as a pull request, or as an issue with a link to open one when Actions may not create pull requests. Major releases of Sendspin have broken things before (9.0 changed the client identity), so review them first.

Run it by hand under **Actions → Update Sendspin → Run workflow**, optionally with a version or as a dry run.

## Status

**Alpha.** Sendspin itself is technical preview — both the protocol and this add-on may change.

## License

Apache-2.0
