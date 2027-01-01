---
default: major
---

# Require Deno 2.9.2

The minimum was Deno 2.2.10. gossamer 10 needs 2.8.2 or newer, and that version
can crash when a client disconnects from a server. Deno 2.8.3 to 2.9.1 pass
every test but one: they misread file times before 1970.
