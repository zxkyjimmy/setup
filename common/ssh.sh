#!/usr/bin/env bash
set -euo pipefail

ssh_dir="$HOME/.ssh"
key_type="ecdsa"
key_bits=521

config_file="$ssh_dir/config"
key_file="$ssh_dir/id_$key_type"

install -d -m 700 $ssh_dir
if [[ ! -e "$key_file" && ! -e "$key_file.pub" ]]; then
  ssh-keygen -t "$key_type" -b "$key_bits" -f "$key_file" -q -N ""
fi
if [[ ! -e "$config_file" ]]; then
  install -m 600 /dev/null "$config_file"
fi
