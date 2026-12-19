# Local LLM

QS Bar widget for monitoring and controlling the local `llama.cpp` server managed by `~/llm/ondemand-proxy.py`.

## What it does

- Displays compact live status (`LLM`, VRAM, or VRAM + RAM) next to the other bar widgets.
- Left-click opens the detail panel showing:
  - Model VRAM usage, total GPU VRAM, GPU utilization, temperature, and power draw.
  - Model RAM (and swap if used) usage.
  - Model CPU usage, PID, uptime, active request count, and idle auto-stop countdown.
  - Explicit **Включить модель** / **Выключить модель** buttons.
- Right-click or middle-click refreshes immediately.
- Never wakes the systemd socket (`127.0.0.1:8080`) during idle status polling.

## Capabilities & I/O

- **Commands run**: `python3` (`bin/llm-ctl`), `nvidia-smi` (read-only GPU and compute-app memory queries).
- **Files read**: `~/llm/.running.json`, `/proc/meminfo`, `/proc/<pid>/stat`, `/proc/<pid>/status`, `/proc/<pid>/cmdline`.
- **Files written**: `<stateDir>/cpu_sample.json` (previous CPU tick sample for instantaneous CPU% calculation).
- **Network**: `127.0.0.1` only (`GET /_control/status`, `POST /_control/start`, `POST /_control/stop` on the local proxy at port `8080`).
- **Privileged commands**: none.
