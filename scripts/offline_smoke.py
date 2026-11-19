"""Exercise the MCP catalog and HTTP cache without calling external providers."""

from __future__ import annotations

import asyncio
import os
import sys

import httpx
import respx
from fastmcp import Client
from fastmcp.client.transports import StdioTransport

from mcp_juridico_brasil._core.http import HTTPClient, _is_retryable
from mcp_juridico_brasil.server import app


async def stdio_catalog() -> set[str]:
    transport = StdioTransport(
        command=sys.executable,
        args=["-m", "mcp_juridico_brasil.server"],
        env=dict(os.environ),
        keep_alive=False,
    )
    async with Client(transport) as client:
        tools = await client.list_tools()
        return {tool.name for tool in tools}


async def main() -> None:
    async with Client(app) as client:
        tools = await client.list_tools()
        names = {tool.name for tool in tools}
        assert "buscar_processo_por_numero" in names
        assert "calcular_proximo_prazo" in names
    stdio_names = await asyncio.wait_for(stdio_catalog(), timeout=45)
    assert stdio_names == names

    with respx.mock:
        route = respx.get("https://example.test/value").mock(
            return_value=httpx.Response(200, json={"ok": True})
        )
        async with HTTPClient("https://example.test/", cache_ttl=300, max_retries=1) as client:
            first = await client.get("value")
            second = await client.get("value")
        assert first == {"ok": True}
        assert second == first
        assert route.call_count == 1

    assert _is_retryable(httpx.ConnectError("offline"))
    assert _is_retryable(httpx.ReadTimeout("timeout"))
    assert not _is_retryable(ValueError("not HTTP"))
    print(f"OFFLINE_SMOKE=PASS tools={len(names)} STDIO=PASS HTTP_CACHE=PASS")


if __name__ == "__main__":
    asyncio.run(main())
