#!/usr/bin/env bash

{
  printf 'export IN_DEVCONTAINER=%q\n' "1"
} >> ~/.bashrc
