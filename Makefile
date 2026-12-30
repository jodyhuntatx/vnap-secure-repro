# SPDX-License-Identifier: Apache-2.0
# Build, test and reproduction targets.
#   make image       station image: the Vanetza-NAP base with the patch set -> vnap:r2-p22 (also vnap:latest)
#   make origs       the same image from the unpatched upstream sources, for comparison
#   make pki-image   per-run PKI image (vnapctl also builds it, and the other helper images, on first use)
#   make msgcheck    offline message checker vnap:msgcheck (after make image)
#   make test        the harness's unit tests, the patch set's diffs and documentation links (no Docker)
#   make reanalyse   recompute the published frontiers from reference-results/ and check every value
#   make figures     redraw the paper's figures into runs/figures/ and compare them with the published ones
#   make quick-run   smoke test: one seed of one stage C policy and the baseline, about 25 minutes
#   make diffs       regenerate patches/vanetza-nap/diffs/ after editing the patch set
#   make submodule   fetch C-ITS-PKI (external/C-ITS-PKI) at the pinned commit
# Variables: IMAGE (default vnap:r2-p22), VANETZA_NAP_DIR (default ~/vanetza-nap).

SHELL := /bin/bash
FIGURES_PY = scripts/figures/.venv/bin/python

.PHONY: image origs pki-image msgcheck test test-sim diffs diffs-check docs-check reanalyse figures figures-deps quick-run submodule

image:
	scripts/build/docker-build.sh

origs:
	scripts/build/docker-build.sh origs

pki-image:
	sim/images/pki/build.sh

msgcheck:
	sim/images/msgcheck/build-msgcheck.sh

test: test-sim diffs-check docs-check

test-sim:
	cd sim && python3 -m unittest discover -s tests

diffs:
	scripts/build/gen-diffs.sh

diffs-check:
	scripts/build/gen-diffs.sh --check

# relative links and anchors in the Markdown files
docs-check:
	scripts/docs-check.py

reanalyse:
	scripts/reference/reanalyse.sh

# matplotlib at the pinned version (scripts/figures/requirements.txt), so the figures come out byte for byte
figures: figures-deps
	@for f in scripts/figures/*.py; do $(FIGURES_PY) $$f > /dev/null || exit 1; done
	@status=0; for r in reference-results/figures/*.png; do f=runs/figures/$$(basename $$r); \
	  if cmp -s $$f $$r; then echo "$$f: the same as published"; \
	  else echo "$$f: differs from reference-results/figures/"; status=1; fi; done; exit $$status

figures-deps:
	@[ -x $(FIGURES_PY) ] || python3 -m venv scripts/figures/.venv
	@[ scripts/figures/.venv/.installed -nt scripts/figures/requirements.txt ] || \
	  { $(FIGURES_PY) -m pip install -q -r scripts/figures/requirements.txt && touch scripts/figures/.venv/.installed; }

quick-run:
	sim/vnapctl sweep runs/quick --plan sim/plans/quick.toml
	sim/vnapctl frontier runs/quick

submodule:
	git submodule update --init
