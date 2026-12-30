# Changelog

## 0.3.0

- Sendspin 9.1.0 -> 10.0.0 (automatic update). Release notes: https://github.com/Sendspin/sendspin-python-cli/releases/tag/10.0.0

## 0.2.0

- Sendspin pinned to 9.1.0 (was: whatever pip had at build time, aiosendspin 4.4). Music Assistant 2.11 flagged the old client as non-compliant: it sent no player timing fields, which speaker calibration (Sendspin Sync) needs.
- Settings, identity and pairing records now live in `/data/sendspin`, so they survive restarts and updates.
- **Breaking:** Sendspin 9 derives the client ID from a generated identity. After this update the player shows up in Music Assistant as a new player; re-add it to groups and remove the old one. The `client_id` option is ignored.
- A delay set by Music Assistant is kept across restarts. The `static_delay_ms` option only overrides it when you change the option.

## 0.1.3

- Larger PulseAudio buffer, RT priority, PCM format and a default delay against underruns.
