"""Shared runtime for DataWibble language packs (MIT).

Only uses the public pack contract (PACK-API.md, version 1):
- the shared workspace volume for Parquet data exchange, and
- API_URL + DW_TOKEN (bearer) for the ~temp session tables.

Nothing here imports or copies DataWibble platform code.
"""

__version__ = "1.0.0"
