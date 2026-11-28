#!/usr/bin/env python3
"""Вшивает PROXY_PASSWORD в EmbeddedSecrets.swift в закодированном виде (XOR с одноразовым pad).

Запускается только в CI. Файл в репозитории не коммитится: CI меняет рабочую копию перед сборкой.
Использование: PROXY_PASSWORD=... python3 scripts/embed_secrets.py HydrogenChat/Services/EmbeddedSecrets.swift
"""
import os
import secrets
import sys

password = os.environ.get("PROXY_PASSWORD", "").strip()
path = sys.argv[1]

if not password:
    print("PROXY_PASSWORD пустой: пароль не вшит, приложение спросит его в настройках.")
    sys.exit(0)

data = password.encode("utf-8")
pad = secrets.token_bytes(len(data))
encoded = bytes(a ^ b for a, b in zip(data, pad))


def as_swift_array(values):
    return "[" + ", ".join(str(v) for v in values) + "]"


source = f"""// Сгенерировано в CI из секрета PROXY_PASSWORD. Не редактировать и не коммитить.
enum EmbeddedSecrets {{
    static let encodedProxyPassword: [UInt8] = {as_swift_array(encoded)}
    static let pad: [UInt8] = {as_swift_array(pad)}

    static var proxyPassword: String? {{
        guard !encodedProxyPassword.isEmpty, encodedProxyPassword.count == pad.count else {{
            return nil
        }}
        let bytes = zip(encodedProxyPassword, pad).map {{ $0 ^ $1 }}
        return String(bytes: bytes, encoding: .utf8)
    }}
}}
"""

with open(path, "w", encoding="utf-8") as fh:
    fh.write(source)

print(f"Пароль вшит в {path} ({len(data)} байт).")
