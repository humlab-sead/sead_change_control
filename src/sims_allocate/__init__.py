"""Gets the IDs and UUIDs of the tracked rows in a change request. Start with `allocate`."""

from sims_allocate.allocation import allocate
from sims_allocate.keys import AllocationError, Row

__all__ = ["AllocationError", "Row", "allocate"]
