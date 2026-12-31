"""Starts the old version. Its own start file (app-main.py) was never published, so this repeats what the
next published one does at startup: folders, database, API, connections. There are no web pages."""
from pathlib import Path

for folder in ("assets", "backups", "cards", "logs", "source", "card_types"):
    Path("/config", folder).mkdir(parents=True, exist_ok=True)

from alembic import command
from alembic.config import Config
from fastapi import FastAPI, Request
from fastapi_pagination import add_pagination

from app.database.session import SQLALCHEMY_DATABASE_URL
from app.dependencies import get_database, get_preferences
from app.internal.connection import initialize_connections
from app.routers.api import api_router
from modules.Debug import contextualize, log

settings = Config()
settings.set_main_option("sqlalchemy.url", SQLALCHEMY_DATABASE_URL)
settings.set_main_option("script_location", "/maker/app/alembic")
command.upgrade(settings, "head")

app = FastAPI()
app.include_router(api_router)
add_pagination(app)


@app.middleware("http")
async def add_log(request: Request, call_next):
    request.state.log = contextualize(log)
    return await call_next(request)


with next(get_database()) as db:
    initialize_connections(db, get_preferences(), log=contextualize(log))
