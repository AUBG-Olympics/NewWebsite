from pathlib import Path

from starlette.config import Config
from starlette.datastructures import CommaSeparatedStrings

config = Config(Path(__file__).resolve().parents[2] / ".env")

ADMINS = set(config("ADMINS", cast=CommaSeparatedStrings))
SHEETS_EDITORS = (
    [] if config("APP_ENV") == "staging"
    else list(config("SHEETS_EDITORS", cast=CommaSeparatedStrings))
)
