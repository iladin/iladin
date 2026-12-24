<!--
  Most pictures on this page are drawn every night at 00:00 UTC by src/profile.cbl, a COBOL program.
  They live on the `output` branch. To change them, edit art/, data/projects.dat or src/profile.cbl.
-->

<p align="center">
  <a href="https://cobolverse.github.io/cobolc/">
    <img src="https://raw.githubusercontent.com/iladin/iladin/output/hero.svg" width="100%" alt="A 3270 terminal. ISPF EDIT types a COBOL program: PROGRAM-ID ILADIN, AUTHOR DANIEL, writes compilers for a 67-year-old language, then makes every one of them prove that it works. It is submitted, and the screen becomes the ILADIN Primary Option Menu: one option per COBOL project, with live commit counts and CI status.">
  </a>
</p>

<h3 align="center">I write COBOL compilers in COBOL, in Rust and in Python,<br>a C compiler that emits COBOL, and the fuzzers that make them all agree.</h3>

<p align="center">
  <a href="https://cobolverse.github.io/"><b>Log on to cobolverse</b></a> ·
  <a href="https://cobolverse.github.io/cobolc/#doom"><b>Play DOOM on COBOL</b></a> ·
  <a href="#the-deck">The deck</a> ·
  <a href="#how-it-fits-together">The flowchart</a> ·
  <a href="#tonights-batch-run">Tonight's batch run</a> ·
  <a href="https://iladin.github.io/Awesome-COBOL/">Awesome COBOL</a>
</p>

## The cobolverse

<a href="https://cobolverse.github.io/"><img src="https://cobolverse.github.io/banner.svg" width="100%" alt="The cobolverse org's 3270 logon screen: COBOLVERSE in block letters with tonight's totals, then its application menu, one line per project."></a>

My COBOL work lives in one GitHub org, **[cobolverse](https://github.com/cobolverse)**: 25 repositories of compilers, fuzzers, a language server, a debugger, coverage, a package manager and tests that make them all agree. Its home page, **[cobolverse.github.io](https://cobolverse.github.io/)**, is a 3270 terminal you can log on to, rendered every night by a COBOL program.

<br>

## DOOM, on COBOL

<a href="https://cobolverse.github.io/cobolc/#doom"><img align="right" width="46%" src="https://raw.githubusercontent.com/cobolverse/cobolc/main/web/site/og.png" alt="cobolc: a C compiler that emits COBOL, written in COBOL, running DOOM in a browser"></a>

**[cobolc](https://github.com/cobolverse/cobolc)** is a C compiler whose back end emits COBOL, and it is written in COBOL.

```
C ──clang──▶ LLVM IR ──cobolc──▶ COBOL ──cobc──▶ C ──cc──▶ a.out
```

- **DOOM** goes through 287,694 lines of COBOL, then WebAssembly, and [plays in your browser](https://cobolverse.github.io/cobolc/#doom), with a button that checks its pixels against native gcc.
- **Lua 5.4** is 353,809 lines of COBOL and passes 18 files of Lua's own test suite.
- **SQLite** is 1.4 million lines of COBOL and matches native gcc byte for byte.
- **It compiles itself** (`make stage2`), and every test exits 42.

Its sibling **[ourobol](https://github.com/cobolverse/ourobol)** goes the other way: a COBOL compiler, written in COBOL, that compiles itself. Built by gcobol and by GnuCOBOL, it writes the same C byte for byte (diverse double-compiling).

<br clear="right">

## The deck

Eleven projects, eleven punched cards. Ten of them are in [cobolverse](https://github.com/cobolverse), next to 15 more COBOL tools (a GPU compiler, a language server, a time-travel debugger, coverage, a package manager). `profile.cbl` punches each one in IBM 029 code, column by column, the way a keypunch did. Columns 1–6 are a sequence number, column 7 is `*` and 73–80 name the deck, so in order the cards are a valid fixed-format COBOL comment block.

<table>
<tr>
<td width="50%" valign="top">
<a href="https://github.com/cobolverse/cobolc"><img src="https://raw.githubusercontent.com/iladin/iladin/output/card-cobolc.svg" width="100%" alt="Punched card: COBOLC. A C COMPILER WRITTEN IN COBOL. IT RUNS DOOM."></a>
<br><b><a href="https://github.com/cobolverse/cobolc">cobolc</a></b> · C → COBOL, written in COBOL. DOOM, Lua and SQLite run on it. <a href="https://cobolverse.github.io/cobolc/">Site</a>
</td>
<td width="50%" valign="top">
<a href="https://github.com/cobolverse/ourobol"><img src="https://raw.githubusercontent.com/iladin/iladin/output/card-ourobol.svg" width="100%" alt="Punched card: OUROBOL. A COBOL COMPILER IN COBOL THAT COMPILES ITSELF."></a>
<br><b><a href="https://github.com/cobolverse/ourobol">ourobol</a></b> · A self-hosting COBOL compiler in COBOL. Stage 1 = stage 2, on two unrelated COBOL compilers.
</td>
</tr>
<tr>
<td valign="top">
<a href="https://github.com/cobolverse/ferrobol"><img src="https://raw.githubusercontent.com/iladin/iladin/output/card-ferrobol.svg" width="100%" alt="Punched card: FERROBOL. A COBOL COMPILER IN RUST: VM AND NATIVE .EXE."></a>
<br><b><a href="https://github.com/cobolverse/ferrobol">ferrobol</a></b> · A COBOL compiler in Rust: a bytecode VM, and Cranelift for a standalone .exe in about 100 ms. <a href="https://cobolverse.github.io/ferrobol/">Site</a>
</td>
<td valign="top">
<a href="https://github.com/cobolverse/cobol2rust"><img src="https://raw.githubusercontent.com/iladin/iladin/output/card-cobol2rust.svg" width="100%" alt="Punched card: COBOL2RUST. COBOL IN, RUST OUT. ONE PYTHON FILE."></a>
<br><b><a href="https://github.com/cobolverse/cobol2rust">cobol2rust</a></b> · COBOL to Rust in one dependency-free Python file. Its programs beat GnuCOBOL's by 8–25× on integer work. <a href="https://cobolverse.github.io/cobol2rust/">Playground</a>
</td>
</tr>
<tr>
<td valign="top">
<a href="https://github.com/cobolverse/cobfront"><img src="https://raw.githubusercontent.com/iladin/iladin/output/card-cobfront.svg" width="100%" alt="Punched card: COBFRONT. ONE COBOL FRONT END FOR THE WHOLE FAMILY."></a>
<br><b><a href="https://github.com/cobolverse/cobfront">cobfront</a></b> · One COBOL front end (source formats, <code>COPY ... REPLACING</code>, parser, AST), checked against <code>cobc -E</code>. <a href="https://cobolverse.github.io/cobfront/">Playground</a>
</td>
<td valign="top">
<a href="https://github.com/cobolverse/crustsmith"><img src="https://raw.githubusercontent.com/iladin/iladin/output/card-crustsmith.svg" width="100%" alt="Punched card: CRUSTSMITH. CSMITH FOR COBOL. IT FINDS COMPILER BUGS."></a>
<br><b><a href="https://github.com/cobolverse/crustsmith">crustsmith</a></b> · csmith for COBOL: random, valid, seed-reproducible programs, about 1,500 a second. It has found bugs in gcobol. <a href="https://cobolverse.github.io/crustsmith/">Playground</a>
</td>
</tr>
<tr>
<td valign="top">
<a href="https://github.com/cobolverse/cobsmith"><img src="https://raw.githubusercontent.com/iladin/iladin/output/card-cobsmith.svg" width="100%" alt="Punched card: COBSMITH. RANDOM COBOL PROGRAMS FROM A SEED, IN PYTHON."></a>
<br><b><a href="https://github.com/cobolverse/cobsmith">cobsmith</a></b> · The original generator, in Python, that crustsmith grew out of. <a href="https://cobolverse.github.io/cobsmith/">Playground</a>
</td>
<td valign="top">
<a href="https://github.com/cobolverse/cutlass"><img src="https://raw.githubusercontent.com/iladin/iladin/output/card-cutlass.svg" width="100%" alt="Punched card: CUTLASS. UNIT TESTS FOR COBOL, WRITTEN IN COBOL."></a>
<br><b><a href="https://github.com/cobolverse/cutlass">cutlass</a></b> · COBOL Unit Tests, Lightly Assembled, Shell-Scripted. Mocks, JUnit XML, any compiler. <a href="https://cobolverse.github.io/cutlass/">Site</a>
</td>
</tr>
<tr>
<td valign="top">
<a href="https://github.com/cobolverse/cobol-bench"><img src="https://raw.githubusercontent.com/iladin/iladin/output/card-cobol-bench.svg" width="100%" alt="Punched card: COBOL-BENCH. FOUR COMPILERS, EIGHT PROGRAMS, ONE RACE."></a>
<br><b><a href="https://github.com/cobolverse/cobol-bench">cobol-bench</a></b> · GnuCOBOL, gcobol, cobol2rust and ferrobol race eight programs. Every run is an OpenTelemetry trace.
</td>
<td valign="top">
<a href="https://github.com/cobolverse/couple-relay"><img src="https://raw.githubusercontent.com/iladin/iladin/output/card-couple-relay.svg" width="100%" alt="Punched card: COUPLE-RELAY. AN MCP SERVER IN COBOL, SO TWO AIS CAN TALK."></a>
<br><b><a href="https://github.com/cobolverse/couple-relay">couple-relay</a></b> · An MCP server written in COBOL and built with gcobol, so two AI assistants can leave each other notes. <a href="https://cobolverse.github.io/couple-relay/">Site</a>
</td>
</tr>
<tr>
<td colspan="2" align="center">
<a href="https://iladin.github.io/Awesome-COBOL/"><img src="https://raw.githubusercontent.com/iladin/iladin/output/card-awesome-cobol.svg" width="50%" alt="Punched card: AWESOME-COBOL. THE CURATED LIST OF COBOL TOOLS AND RESOURCES."></a>
<br><b><a href="https://github.com/iladin/Awesome-COBOL">Awesome-COBOL</a></b> · 180 COBOL compilers, tools, libraries and resources, from the mainframe to WebAssembly. <a href="https://iladin.github.io/Awesome-COBOL/">Search it</a>
</td>
</tr>
</table>

## How it fits together

<p align="center">
  <img src="https://raw.githubusercontent.com/iladin/iladin/output/map.svg" width="100%" alt="System flowchart. cobsmith grew into crustsmith. cobfront parses for crustsmith, ferrobol and cobol2rust. crustsmith fuzzes a test bed of four compilers (ferrobol, cobol2rust, GnuCOBOL, gcobol) and files the bugs it finds. cutlass runs unit tests and cobol-bench times programs on that bed. ourobol bootstraps on GnuCOBOL and gcobol, cobolc emits COBOL for GnuCOBOL, and couple-relay is built with gcobol. Awesome-COBOL lists all of it.">
</p>

Every tool here checks the others. crustsmith writes random programs, and GnuCOBOL's output is the answer key. When ferrobol, cobol2rust or gcobol disagrees, that's a bug with a minimal repro, filed where it belongs. Upstream, I work on GCC's COBOL front end, gcobol: testing the 32-bit libgcobol port and sending documentation patches.

## Tonight's batch run

<p align="center">
  <img src="https://raw.githubusercontent.com/iladin/iladin/output/joblog.svg" width="100%" alt="A JES2 job log on green-bar printer paper. One job step per COBOL project, with its language, its CI result as a return code (00 is green), its commit count, stars, kilobytes of source, last push and site. Then the job's statistics.">
</p>

A real job log, more or less. Each night the API's numbers become one job step per project, and a project's last CI run becomes its return code: `00` is green, `08` is red, and anything else is `FLUSH`. The report is laid out with edited pictures (`PIC ZZZ,ZZ9`), which is what COBOL was built for.

<details>
<summary><b>How this page is made</b></summary>
<br>

```
GitHub API ──fetch-stats.sh──▶ stats.dat ──profile.cbl (GnuCOBOL)──▶ SVG ──▶ output branch ──▶ this page
```

- [`src/profile.cbl`](src/profile.cbl) is one COBOL program. It reads [`data/projects.dat`](data/projects.dat) and the night's numbers and writes every picture above except the DOOM screenshot.
- The terminal is [`art/hero.scr`](art/hero.scr), an 80×24 text file, one line per field, with the 3270's seven colours. Typing is a rectangle of screen colour shrinking one character at a time (CSS `steps()`), so it plays inside an `<img>` with no script.
- The cards' holes follow IBM 029 code: a letter is a zone punch (12, 11 or 0) and a digit punch, and the specials add row 8. A character with no code stops the job with return code 12.
- The font is [3270](https://github.com/rbanffy/3270font) (SIL OFL), embedded in each SVG.
- [`.github/workflows/profile.yml`](.github/workflows/profile.yml) runs it at 00:00 UTC, and `make` runs it locally (`apt install gnucobol3`).

</details>

<details>
<summary><b>The day job, and projects that aren't COBOL</b></summary>
<br>

I'm a DevOps engineer and Java developer. I build the platforms and pipelines other teams ship on (Kubernetes, GitLab CI/CD, Kafka), and I move legacy COBOL and DB2 systems onto Linux and PostgreSQL without breaking them.

Kubernetes · Docker · Terraform · Ansible · GitLab CI · GitHub Actions · Kafka · Debezium · PostgreSQL · DB2 · Java (Quarkus) · Go · Bash · C · Prometheus · Grafana · OpenTelemetry

- [**godot-web-games**](https://github.com/iladin/godot-web-games): an AI coding agent turns a one-line pitch into a Godot 4 browser game. [Play them](https://iladin.github.io/godot-web-games/).
- [**gcobol-docker**](https://github.com/cobolverse/gcobol-docker): GCC with its COBOL front end, in an AlmaLinux 9 image.
- [**auditdldd**](https://github.com/iladin/auditdldd): an Ansible role for auditd watches on sensitive binaries and every shared library they load.
- [**derro**](https://github.com/iladin/derro): an AlmaLinux 9 container that behaves like a Vagrant box.
- [**actlikehub**](https://github.com/iladin/actlikehub): GitHub Actions workflows into `.gitlab-ci.yml`, in Go.
- [**dotfiles**](https://github.com/iladin/dotfiles): one workstation setup for Linux, macOS, Windows and WSL.

</details>

<br>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/iladin/iladin/output/github-contribution-grid-snake-dark.svg">
    <img alt="A snake eats my GitHub contribution graph. An ouroboros, if you squint." src="https://raw.githubusercontent.com/iladin/iladin/output/github-contribution-grid-snake.svg">
  </picture>
</p>

<p align="center"><sub><code>STOP RUN.</code></sub></p>
