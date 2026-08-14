#!/usr/bin/env bash
set -e

apt-get update
apt-get install -y singular
rm -rf /var/lib/apt/lists/*
