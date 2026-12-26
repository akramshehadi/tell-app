# Issues

Every problem found while testing Tell, with its state. Newest round last. An issue is closed only after the fix was seen working in the running app.

| # | Round | Found | Issue | State |
|---|-------|-------|-------|-------|
| 1 | build | self-test on the 160 Hz display | The first two plays right after launch had late frames (gaps of 20 ms and 69 ms against a 6.25 ms frame) and were voided. Voiding is correct, but a first play that never counts would feel broken. | open |
