# TODO

- TODO#2 Remove the `sudo rm -f` workaround for uutils `install` once Ubuntu 26.04 ships a rust-coreutils release that fixes uutils/coreutils#11532 (also tracked as uutils/coreutils#12407 and Launchpad bug #2146464). Find the workaround with `git grep -n 'uutils/coreutils#11532'`; it precedes each `install ... /dev/stdin` in `scripts/`. Verify with `make test`, whose re-run step in `scripts/test_installation.sh` catches a regression.

Next ID: TODO#5
