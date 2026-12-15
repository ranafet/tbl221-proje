#!/bin/env bash
set -euo pipefail

# install.sh - installs TBL217 System Resources Monitor
# Copyright (C) 2026 Yiğit Cemal Öztürk, Murat Karatekin
# See LICENSE for more details

# for coloured error reporting
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m'

# clone url
CLONE_FROM="https://github.com/ranafet/tbl221-proje.git"

report_error() {
    echo -e "${RED}Error: $1${NC}"
}
report_success() {
    echo -e "${GREEN}Success: $1${NC}"
}

report_warning() {
    echo -e "${YELLOW}Warning: $1${NC}"
}

# figure out the package manager (deb - rpm)
if command -v deb &> /dev/null; then
    PACKAGE_MANAGER="deb"
elif command -v rpm &> /dev/null; then
    PACKAGE_MANAGER="rpm"
else
    PACKAGE_MANAGER="pipx"
    exit 1
fi

# if git is absent, abort
if ! command -v git &> /dev/null; then
    report_error "Git is not installed"
    exit 1
fi

# check presence of systemd
if [ -f /etc/systemd/system ]; then
    SYSTEMD_PRESENT=true
else
    SYSTEMD_PRESENT=false
fi

# abort if systemd is not present
if [ "$SYSTEMD_PRESENT" = false ]; then
    report_error "systemd is not present on this system"
    exit 1
fi

# abort if python build tools are not present
if ! command -v python3 pip poetry &> /dev/null; then
    report_error "python build tools are not present"
    exit 1
fi

# abort if make is not present
if ! command -v make &> /dev/null; then
    report_error "make is not present"
    exit 1
fi

# clone the repository to /tmp
git clone "$CLONE_FROM" /tmp/tbl221-resmon || (report_error "git clone failed" && exit 1)
report_success "cloned successfully"

# change directory to the cloned repository
pushd /tmp/tbl221-resmon
  # install dependencies using poetry
  poetry install || (report_error "poetry install failed" && exit 1)
  report_success "dependencies installed"
  # build the project
  make build || (report_error "make build failed" && exit 1)
  report_success "built project successfully"
  # for deb systems, the package is in dist/deb
  if [ "$PACKAGE_MANAGER" = "deb" ]; then
    dpkg -i dist/deb/*.deb || (report_error "dpkg -i failed" && exit 1)
    report_success "installed deb package successfully"
  fi
  # for rpm systems, the package is in dist/rpm/noarch
  if [ "$PACKAGE_MANAGER" = "rpm" ]; then
    rpm -i dist/rpm/noarch/*.rpm || (report_error "rpm -i failed" && exit 1)
    report_success "installed rpm package successfully"
  fi
  # for neither, use pipx install
  if [ "$PACKAGE_MANAGER" = "pipx" ]; then
    pipx install dist/*.whl || (report_error "pipx install failed" && exit 1)
    report_success "installed pipx package successfully"
  fi
# get out of the directory
popd /tmp/tbl221-resmon
rm -rf /tmp/tbl221-resmon
