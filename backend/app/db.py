"""Database engine and session handling (SQLite by default, PostgreSQL in Docker)."""
from __future__ import annotations

import os

from sqlalchemy import create_engine
from sqlalchemy.orm import DeclarativeBase, sessionmaker
from sqlalchemy.pool import StaticPool

DATABASE_URL = os.getenv("DATABASE_URL", "sqlite:///./checkers.db")
if DATABASE_URL.startswith("postgres://"):  # some hosts still use the old scheme
    DATABASE_URL = DATABASE_URL.replace("postgres://", "postgresql://", 1)

_engine_args: dict = {}
if DATABASE_URL.startswith("sqlite"):
    _engine_args["connect_args"] = {"check_same_thread": False}
    if ":memory:" in DATABASE_URL:
        _engine_args["poolclass"] = StaticPool  # one shared in-memory DB (tests)

engine = create_engine(DATABASE_URL, **_engine_args)
SessionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)


class Base(DeclarativeBase):
    pass


def init_db() -> None:
    from app import models  # noqa: F401  (registers the tables)

    Base.metadata.create_all(bind=engine)


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
