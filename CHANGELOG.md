# Changelog

## 1.1.0

- Stabilize the Yandex Music progress clock when the Windows media session repeats a stale or zero position.
- Extrapolate recent Windows timeline timestamps while playing; prefer matching live PulseSync position when available.
- Preserve track changes, pause/stop, and genuine seeks; avoid rewinding on a transient zero snapshot.
- Add regression tests for the browser clock and Windows timeline.
