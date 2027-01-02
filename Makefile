# Makefile for Yale Haskell.
#
#   make deps       fetch the Lisp libraries (ocicl install; see ocicl.csv)
#   make            build the compiler and the Haskell 98 executable, and
#                   compile the common library modules into a second one
#                   (not with WARM=no)
#   make haskell-1.2  also build the Haskell 1.2 one (the original system)
#   make test       run the test suite (tests/README.md)
#   make liquid-test  run yale-liquid's tests (tests/liquid/README.md)
#   make warm         the common library modules alone
#   make embed-test   run the tests of Haskell in Lisp files (doc/EMBEDDING.md)
#   make bench      time the benchmark programs (bench/README.md)
#   make profile FILE=prog.hs   profile a Haskell 98 program (sb-sprof)
#   make clean      delete everything under build/
#   make ref        clone the reference implementations into ref/
#
# Dialects are the Prelude/library trees under lib/: haskell98 (Haskell
# 98 and 2010, and GHC's base) and haskell-1.2 (the original system).
# Each gets its own compiled prelude and executable,
# build/$(LISP)/<dialect>/yale-haskell; make builds only haskell98's
# (DIALECTS), make haskell-1.2 the other.  bin/yale-haskell is a link to
# the haskell98 one; an SBCL executable runs another (--haskell1.2,
# $YALE_HASKELL_DIALECT, $YALE_HASKELL_LISP) itself
# (src/cli/startup.lisp).  Build logs go to build/$(LISP)/logs.
#
# LISP=sbcl (the default), ecl, abcl or ccl picks the host Lisp
# (doc/PORTABILITY.md).
#
# SAFE=1 (SBCL only) builds and tests a second system under
# build/sbcl-safe/, beside the usual one, whose Prelude, libraries and
# programs are compiled with type checks (YALE_HASKELL_SAFETY=3, see
# README.md): make SAFE=1, make SAFE=1 test.

LISP     ?= sbcl
SBCL     ?= sbcl
HEAP_MB  ?= 4096
STACK_MB ?= 512
# The saved executable's main thread: its stack is all resident on macOS,
# so it is small; the compiler and programs run in a thread with
# $YALE_HASKELL_STACK_MB (default 512) MB of stack (src/cli/cli.lisp).
IMAGE_STACK_MB ?= 8
ALL_DIALECTS := haskell98 haskell-1.2
DIALECTS ?= haskell98

# YALE_HASKELL_BUILD_NAME is the build's directory under build/
# (src/mumble/cl-config.lisp, yale-haskell.asd, src/cli/startup.lisp).
ifneq ($(filter-out 0,$(SAFE)),)
ifneq ($(LISP),sbcl)
$(error SAFE=1 needs LISP=sbcl)
endif
BUILD_NAME   := sbcl-safe
BUILD_SAFETY := 3
else
BUILD_NAME   := $(LISP)
BUILD_SAFETY :=
endif
export YALE_HASKELL_BUILD_NAME := $(BUILD_NAME)

Y2       := $(CURDIR)
BUILD    := build/$(BUILD_NAME)
LOGS     := $(BUILD)/logs

# bin/yale-haskell is a link to the usual build's executable (SBCL's).
RUN_YALE := $(if $(filter sbcl,$(BUILD_NAME)),bin,$(BUILD)/haskell98)/yale-haskell

export Y2
export HASKELL := $(Y2)

# The executable with the common library modules in it (see warm below)
ifeq ($(WARM)$(BUILD_NAME),sbcl)
LIBRARY_IMAGE := $(if $(filter haskell98,$(DIALECTS)),$(BUILD)/haskell98/yale-haskell-library)
LIBRARY_SOURCES := $(shell find lib/haskell98 -name '*.h[siu]')
endif

COMPILER_SOURCES := $(shell find src tools/build -name '*.mumble' -o -name '*.lisp')

RUN_SBCL = $(SBCL) --dynamic-space-size $(HEAP_MB) --control-stack-size $(STACK_MB) --non-interactive --no-userinit

# $(RUN_LISP) FILE $(ARGS_SEP) ARGS... loads FILE in the host Lisp and
# exits, with status 1 on an error.
ECL      ?= ecl
# ABCL runs on the JVM, started directly (not through a wrapper
# script) to give it a large stack and heap.
ABCL_JAR ?= $(firstword $(wildcard /opt/homebrew/opt/abcl/libexec/abcl.jar \
  /usr/local/opt/abcl/libexec/abcl.jar /usr/share/java/abcl.jar))
JAVA     ?= java
ABCL     ?= $(JAVA) -Xss$(STACK_MB)m -Xmx$(HEAP_MB)m \
  --add-opens java.base/java.lang=ALL-UNNAMED -cp $(ABCL_JAR) org.armedbear.lisp.Main
CCL      ?= ccl
ifeq ($(LISP),sbcl)
RUN_LISP = $(RUN_SBCL) --load
else ifeq ($(LISP),ecl)
RUN_LISP = $(ECL) --norc --shell
else ifeq ($(LISP),abcl)
RUN_LISP = $(ABCL) --noinit --noinform --batch --load tools/build/abcl-run.lisp --
else ifeq ($(LISP),ccl)
RUN_LISP = $(CCL) --no-init --batch --load
else
$(error LISP must be sbcl, ecl, abcl or ccl)
endif

# Environment the compiler expects for dialect $(1).  The safety level is
# the build's, whatever the caller's $YALE_HASKELL_SAFETY says.
dialect_env = PRELUDE=$(Y2)/lib/$(1)/prelude \
  PRELUDEBIN=$(Y2)/$(BUILD)/$(1)/prelude \
  HASKELL_LIBRARY=$(Y2)/lib/$(1) \
  LIBRARYBIN=$(Y2)/$(BUILD)/$(1)/lib \
  YALE_HASKELL_SAFETY=$(BUILD_SAFETY)

# Run a build step quietly, keeping the full output in a log file.
# $(1) = log name, $(2) = command.  The .start file dates the start of the
# step, so scripts/ratchet.sh can tell whether the log covers everything.
define step
	@mkdir -p $(LOGS)
	@touch $(LOGS)/$(1).start
	@printf '  %-22s %s\n' $(1) '$(LOGS)/$(1).log'
	@$(2) > $(LOGS)/$(1).log 2>&1 || { tail -40 $(LOGS)/$(1).log; \
	  echo "*** $(1) failed; full log in $(LOGS)/$(1).log"; exit 1; }
endef

.PHONY: all compiler warm test liquid-test embed-test bench profile clean ref deps $(ALL_DIALECTS)
.SECONDEXPANSION:
.SECONDARY:

all: $(DIALECTS) $(LIBRARY_IMAGE)
	@echo "Built $(foreach d,$(DIALECTS),$(BUILD)/$(d)/yale-haskell).  Run $(RUN_YALE) [file.hs]."

compiler: $(BUILD)/.compiler-stamp

$(ALL_DIALECTS): %: $(BUILD)/%/yale-haskell

$(BUILD)/.compiler-stamp: $(COMPILER_SOURCES)
	$(call step,compiler,$(RUN_LISP) tools/build/compiler.lisp)
	@touch $@

# The compiler reports Haskell errors without failing, so the prelude
# step also checks its log for them.
HASKELL_ERRORS := (^|: )(internal )?error: \[

# The prelude unit is :stable (its sources are never rechecked), so its
# old binaries must be removed for it to be recompiled.
$(BUILD)/%/.prelude-stamp: $(BUILD)/.compiler-stamp $$(wildcard lib/%/prelude/*)
	@rm -rf $(BUILD)/$*/prelude
	$(call step,$*-prelude,env $(call dialect_env,$*) $(RUN_LISP) tools/build/prelude.lisp)
	@if grep -aEq '$(HASKELL_ERRORS)' $(LOGS)/$*-prelude.log; then \
	  grep -aE -A3 '$(HASKELL_ERRORS)' $(LOGS)/$*-prelude.log | head -40; \
	  echo "*** $*-prelude had compile errors; full log in $(LOGS)/$*-prelude.log"; exit 1; fi
	@touch $@

# SBCL saves an image with ASDF's program-op (tools/build/image.lisp,
# yale-haskell.asd); other Lisps get a launcher script (launcher.lisp).
ifeq ($(LISP),sbcl)
$(BUILD)/%/yale-haskell: $(BUILD)/%/.prelude-stamp yale-haskell.asd mumble.asd
	$(call step,$*-image,env $(call dialect_env,$*) YALE_HASKELL_DIALECT=$* \
	  YALE_HASKELL_EXECUTABLE=$(Y2)/$@ $(SBCL) --dynamic-space-size $(HEAP_MB) \
	  --control-stack-size $(IMAGE_STACK_MB) --non-interactive --no-userinit \
	  --load tools/build/image.lisp)
else ifeq ($(LISP),ccl)
$(BUILD)/%/yale-haskell: $(BUILD)/%/.prelude-stamp
	$(call step,$*-image,env $(call dialect_env,$*) $(CCL) --no-init --batch \
	  --eval '(load "tools/build/launcher.lisp")' -- $(Y2)/$@)
else
$(BUILD)/%/yale-haskell: $(BUILD)/%/.prelude-stamp
	$(call step,$*-image,env $(call dialect_env,$*) $(RUN_LISP) tools/build/launcher.lisp $(ARGS_SEP) $(Y2)/$@)
endif

deps:
	ocicl install

# The common library modules, compiled before a program needs them and, on
# SBCL, in an executable that holds them (tools/build/warm): a part of make,
# unless WARM=no.
warm: $(DIALECTS)
	@tools/build/warm

$(BUILD)/haskell98/yale-haskell-library: $(BUILD)/haskell98/yale-haskell tools/build/warm $(LIBRARY_SOURCES)
	$(call step,library-image,tools/build/warm)

# TESTFLAGS: options and paths for tests/run-tests
test: all
	@YALE_HASKELL_EXE=$(RUN_YALE) tests/run-tests $(TESTFLAGS)

# yale-liquid (tests/liquid/README.md); needs Z3 for the solver tests
liquid-test:
	@tests/liquid/run-tests

# #@hs{ ... }# in Lisp files (doc/EMBEDDING.md)
embed-test: all
	@tests/embed/run-tests

bench: all
	@bench/run-bench $(BENCHFLAGS)

profile: all
	@test -n "$(FILE)" || { echo "usage: make profile FILE=prog.hs"; exit 2; }
	@env $(call dialect_env,haskell98) PROFILE_FILE=$(abspath $(FILE)) \
	  $(RUN_SBCL) --load tools/build/profile.lisp 2>&1 \
	  | sed -n '/Self  *Total/,$$p'

clean:
	rm -rf build

ref: ref/hugs98 ref/haskell-report ref/haskell2010-report ref/haskell-1.x ref/ghc-3.02

ref/hugs98:
	git clone --depth 1 https://github.com/augustss/hugs98-plus-Sep2006 $@

ref/haskell-report:
	git clone --depth 1 -b h98 https://github.com/haskell/haskell-report $@

# The Haskell 2010 Report (tools/conformance/h2010-exports.py reads its
# library chapters).
ref/haskell2010-report:
	git clone --depth 1 https://github.com/haskell/haskell-report $@

# Haskell 1.2/1.3/1.4 Reports.  PostScript is converted to PDF and text
# when Ghostscript and pdftotext are installed.
OLD_REPORTS := haskell-report-1.2.ps.gz haskell-report-1.3.ps.gz \
	haskell-report-1.4.ps.gz haskell-report-1.4-html.tar.gz \
	haskell-library-1.4.ps.gz haskell-library-1.4-html.tar.gz \
	from12to13.html from13to14.html

ref/haskell-1.x:
	mkdir -p $@.tmp
	cd $@.tmp && for f in $(OLD_REPORTS); do \
	  curl -sfLO https://www.haskell.org/definition/$$f || exit 1; done
	cd $@.tmp && for t in *.tar.gz; do tar xzf $$t; done
	-cd $@.tmp && for p in *.ps.gz; do b=$${p%.ps.gz}; \
	  gunzip -c $$p > $$b.ps && ps2pdf $$b.ps $$b.pdf && \
	  pdftotext -layout $$b.pdf $$b.txt; rm -f $$b.ps; done
	mv $@.tmp $@

# GHC 3.02 (1998), a Haskell 1.4 implementation.  The tarball unpacks
# as fptools/.
ref/ghc-3.02:
	mkdir -p $@.tmp
	curl -sfL https://downloads.haskell.org/~ghc/3.02/ghc-3.02-src.tar.gz \
	  | tar xz -C $@.tmp
	mv $@.tmp/fptools $@ && rmdir $@.tmp
