#!/usr/bin/env python3
"""Helpers shared by the ReIMAGINE client patchers in this folder.

Only for the ReIMAGINE ImagineClient.exe of 2020-12-17 (23,429,120 bytes).

ReIMAGINE's comp_client.dll refuses to start the game if the client's .text
section is not the one it knows (it compares a SHA-1 of it). A patcher that
changes the client's code therefore also updates that stored hash in
comp_client.dll next to the exe (original kept as comp_client.dll.orig).
"""
import hashlib
import os
import shutil
import struct
import sys

IMAGE_BASE = 0x400000
EXPECTED_SIZE = 23429120


def file_offset(data, va):
    """Map a virtual address to a file offset using the PE section table."""
    pe = struct.unpack_from('<I', data, 0x3c)[0]
    sections = struct.unpack_from('<H', data, pe + 6)[0]
    opt_size = struct.unpack_from('<H', data, pe + 20)[0]
    table = pe + 24 + opt_size
    rva = va - IMAGE_BASE
    for i in range(sections):
        s = table + 40 * i
        vsize, vaddr, rsize, raw = struct.unpack_from('<IIII', data, s + 8)
        if vaddr <= rva < vaddr + max(vsize, rsize):
            return raw + (rva - vaddr)
    raise ValueError(f'address {va:#x} not in any section')


def text_sha1(data):
    """SHA-1 of the .text section as comp_client.dll computes it
    (0x401000, 0x12ca000 bytes; the section is not relocated)."""
    off = file_offset(data, 0x401000)
    return hashlib.sha1(bytes(data[off:off + 0x12ca000])).digest()


def update_dll_hash(dll_path, old_hash, new_hash, out_path=None):
    """Replace the .text hash comp_client.dll expects."""
    if old_hash == new_hash:
        return
    dll = bytearray(open(dll_path, 'rb').read())
    if dll.count(new_hash) == 1 and dll.count(old_hash) == 0:
        print(f'{dll_path}: already expects this client')
        if out_path:
            open(out_path, 'wb').write(dll)
        return
    if dll.count(old_hash) != 1:
        sys.exit(f'{dll_path}: could not find the expected client hash; '
                 'the exe was written but the game will refuse to start')
    pos = dll.find(old_hash)
    dll[pos:pos + 20] = new_hash
    if out_path:
        open(out_path, 'wb').write(dll)
        print(f'written {out_path}')
    else:
        backup = dll_path + '.orig'
        if not os.path.exists(backup):
            shutil.copyfile(dll_path, backup)
            print(f'original kept as {backup}')
        open(dll_path, 'wb').write(dll)
        print(f'{dll_path}: updated the client hash')
