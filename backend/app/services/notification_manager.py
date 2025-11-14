from __future__ import annotations

from collections import defaultdict
from datetime import datetime, timezone
from typing import Any, DefaultDict

from fastapi import WebSocket


class NotificationManager:
    """Tracks websocket connections and pushes structured events per user."""

    def __init__(self) -> None:
        self._connections: DefaultDict[int, set[WebSocket]] = defaultdict(set)

    async def connect(self, user_id: int, websocket: WebSocket) -> None:
        await websocket.accept()
        self._connections[user_id].add(websocket)

    async def disconnect(self, user_id: int, websocket: WebSocket) -> None:
        connections = self._connections.get(user_id)
        if not connections:
            return
        connections.discard(websocket)
        if not connections:
            self._connections.pop(user_id, None)

    async def push_event(self, user_id: int, event: str, payload: dict[str, Any]) -> None:
        """Send an event to all sockets subscribed for the given user."""
        if user_id not in self._connections:
            return

        event_body = {
            "event": event,
            "data": payload,
            "timestamp": datetime.now(timezone.utc).isoformat(),
        }
        stale_connections: list[WebSocket] = []
        for connection in list(self._connections[user_id]):
            try:
                await connection.send_json(event_body)
            except RuntimeError:
                stale_connections.append(connection)
            except Exception:
                stale_connections.append(connection)

        for connection in stale_connections:
            await self.disconnect(user_id, connection)


notification_manager = NotificationManager()

