# app/core/security.py

from __future__ import annotations
from types import SimpleNamespace
from typing import Final

import bcrypt
from passlib.context import CryptContext

# Ưu tiên bcrypt_sha256 (không giới hạn 72 bytes), vẫn verify được hash cũ (bcrypt)
pwd_context: Final = CryptContext(
    schemes=["bcrypt_sha256", "bcrypt"],
    deprecated="auto",
)

# Bcrypt cổ điển chỉ nhận tối đa 72 bytes
_BCRYPT_MAX_BYTES: Final = 72
_LEGACY_BCRYPT_PREFIXES: Final = ("$2a$", "$2b$", "$2y$", "$2x$", "$2$")

# Passlib 1.7.x kỳ vọng bcrypt.__about__.__version__
if not hasattr(bcrypt, "__about__"):  # pragma: no cover (shim chống cảnh báo)
    bcrypt.__about__ = SimpleNamespace(
        __version__=getattr(bcrypt, "__version__", "unknown")
    )


def hash_password(password: str) -> str:
    """
    Hash mật khẩu mới bằng bcrypt_sha256 (không giới hạn 72 bytes).
    """
    # Không cần chỉ định scheme vì context đã ưu tiên bcrypt_sha256
    return pwd_context.hash(password)


def verify_password(plain_password: str, hashed_password: str) -> bool:
    """
    Verify mật khẩu. Nếu gặp hash cũ (bcrypt) thì tự động truncate về 72 bytes
    trước khi check để tránh ValueError từ backend bcrypt.
    """
    if _looks_like_legacy_bcrypt(hashed_password):
        return _verify_legacy_bcrypt(plain_password, hashed_password)
    # bcrypt_sha256 (hoặc các hash hợp lệ khác trong context)
    return pwd_context.verify(plain_password, hashed_password)


def needs_rehash(hashed_password: str) -> bool:
    """
    Cho biết có nên nâng cấp hash sang bcrypt_sha256 không.
    - True nếu hash đang là bcrypt cũ hoặc policy context muốn cập nhật rounds.
    """
    # Hash cũ (bắt đầu bằng $2x$/$2a$/$2y$/$2b$/...) ⇒ nên nâng cấp
    if _looks_like_legacy_bcrypt(hashed_password):
        return True
    # Với bcrypt_sha256, để passlib tự quyết định theo policy (rounds, params…)
    try:
        return pwd_context.needs_update(hashed_password)
    except Exception:
        # Nếu format lạ → coi như cần nâng cấp khi user login thành công
        return True


# -------------------- helpers --------------------

def _looks_like_legacy_bcrypt(hashed_password: str) -> bool:
    return bool(hashed_password) and hashed_password.startswith(_LEGACY_BCRYPT_PREFIXES)


def _verify_legacy_bcrypt(plain_password: str, hashed_password: str) -> bool:
    # Truncate về 72 bytes (theo chuẩn bcrypt) để tránh ValueError khi verify
    candidate = _truncate_to_72_bytes(plain_password).encode("utf-8")
    return bcrypt.checkpw(candidate, hashed_password.encode("utf-8"))


def _truncate_to_72_bytes(password: str) -> str:
    if not password:
        return password
    b = password.encode("utf-8")
    if len(b) <= _BCRYPT_MAX_BYTES:
        return password
    # Cắt theo bytes, bỏ các byte thừa không hợp lệ ở cuối
    return b[:_BCRYPT_MAX_BYTES].decode("utf-8", "ignore")
