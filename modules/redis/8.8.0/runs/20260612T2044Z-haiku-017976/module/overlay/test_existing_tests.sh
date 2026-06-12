#!/bin/bash
set -e
cd "$(dirname "$(realpath "$0")")"
make -C src test
