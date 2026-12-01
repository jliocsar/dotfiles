# Printing (only when the user says so)

**Never print on your own.** Print only when the user asks for it in their own words, and only the pages they named. A test print is their call. Offer it as a choice.

## JC's home printer: HP DeskJet 2800 series

Read over IPP on 2026-12-01, firmware TIP1CN2629AR:

| | |
|---|---|
| address | on the home LAN; find it with `ippfind` (driverless IPP, `ipps://<ip>:631/ipp/print`) |
| CUPS queue | `HP_DeskJet_2800`: driverless IPP Everywhere, defaults A4 + monochrome |
| paper | A4 (`iso_a4_210x297mm`) loaded |
| unprintable edge | 2.96mm top/left/right, **12.7mm bottom** |
| sides | one-sided only (no duplex) |
| color modes | monochrome, process-monochrome, color, auto |
| formats | PCLm, PWG raster, URF, JPEG (CUPS converts the pdf) |
| ink (12-01) | black 20%, tri-color 50% |

`scripts/check.ts` reads the margins live from the printer each run, and falls back to the values above when it's asleep. It finds the printer through the `HP_DeskJet_2800` queue's device URI. Set `PAPERIZE_QUEUE=<queue>` or `PAPERIZE_PRINTER=<ipp uri>` to check against another printer.

The auto-made `HP_DeskJet_2800_series_…` queue (cups-browsed) hung with "no suitable destination host found". Use `HP_DeskJet_2800`. The queue points at the IP, so if the router gives the printer a new address, recreate it:

```sh
lpadmin -x HP_DeskJet_2800
lpadmin -p HP_DeskJet_2800 -E -v ipps://<ip>:631/ipp/print -m everywhere \
  -D "HP DeskJet 2800 (home)" -o media-default=iso_a4_210x297mm -o print-color-mode-default=monochrome
```

Find the printer: `ippfind` or `avahi-browse -rt _ipp._tcp`. Check that it's awake: `ipptool -tv ipps://<ip>:631/ipp/print get-printer-attributes.test | grep -E 'printer-state|marker-levels'`.

## The print command

```sh
lp -d HP_DeskJet_2800 -o media=iso_a4_210x297mm -o print-color-mode=monochrome -o print-scaling=none \
   [-o page-ranges=3-5] doc.pdf
lpstat -W all -o HP_DeskJet_2800      # job state
```

- **monochrome:** black ink only. The doc is black & white anyway, and this keeps the printer from mixing color ink into black.
- **print-scaling=none:** the page prints at 100%. The checks assume the A4 page as designed.
- **Two-sided by hand** (no duplex): print the odd pages with `-o page-set=odd`, put the stack back in face down, then print the evens with `-o page-set=even -o outputorder=reverse`. Do a 2-page test first.
- **One test page:** `pdfseparate -f N -l N doc.pdf /tmp/pN.pdf` and print that file. That's safer than trusting page-ranges.
