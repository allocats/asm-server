#!/usr/bin/env bash

rm -rvf build/ > /dev/null
mkdir -p build/bin/ > /dev/null

bash src/generate_cache.sh

nasm -f elf64 src/server/server.asm -o build/server.o

ld build/server.o -o build/bin/server
