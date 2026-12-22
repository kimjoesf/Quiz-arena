# Quiz Arena Auto-Test Scripts

This folder contains the automated regression test runner required for CSE 431 / CSE 442.

## Usage (Linux / macOS)

Run static analysis plus all unit and widget tests (no internet or emulator required):

```bash
chmod +x scripts/run_tests.sh
./scripts/run_tests.sh
```

Run all tests **and** build, install via `adb`, and launch a smoke check on a connected Android emulator or USB phone:

```bash
./scripts/run_tests.sh --device
```

## Output

Every run writes a timestamped log file under `test_logs/test_run_<YYYYMMDD_HHMMSS>.log` containing:
1. Dependency resolution (`flutter pub get`)
2. Static analysis (`flutter analyze --no-fatal-infos`)
3. Expanded results for every unit, repository, Firestore conflict, and widget test (`flutter test`)
4. When `--device` is used: APK build, `adb install -r`, activity launch, and filtered `adb logcat` output.
