"""Registry of per-university adapters.

To add a university: write a class in this package that subclasses Adapter,
implement crawl(), and add an instance to ADAPTERS.
"""

from .aumc import AumcAdapter
from .base import Adapter
from .bzu import BzuAdapter
from .fast import FastAdapter
from .lums import LumsAdapter

ADAPTERS: list[Adapter] = [FastAdapter(), LumsAdapter(), BzuAdapter(), AumcAdapter()]

__all__ = ["ADAPTERS", "Adapter"]
