"""Registry of per-university adapters.

To add a university: write a class in this package that subclasses Adapter,
implement crawl(), and add an instance to ADAPTERS.
"""

from .base import Adapter
from .fast import FastAdapter

ADAPTERS: list[Adapter] = [FastAdapter()]

__all__ = ["ADAPTERS", "Adapter"]
