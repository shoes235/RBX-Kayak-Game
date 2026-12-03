"""Use the installed Blender MCP over its standard stdio transport."""
import asyncio
import json
import os
import sys
import tempfile
from pathlib import Path
from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client

async def main():
    uvx = os.environ['BLENDER_UVX']
    env = dict(os.environ)
    env['DISABLE_TELEMETRY'] = 'true'
    env['BLENDER_MCP_DISABLE_TELEMETRY'] = '1'
    params = StdioServerParameters(command=uvx, args=['mcp-for-blender'], env=env)
    log = open(Path(tempfile.gettempdir()) / 'paddle-blender-mcp.log', 'a', encoding='utf-8')
    async with stdio_client(params, errlog=log) as (read, write):
        async with ClientSession(read, write) as session:
            await session.initialize()
            if len(sys.argv) == 1:
                result = await session.list_tools()
                print(result.model_dump_json())
            else:
                request = json.loads(Path(sys.argv[1]).read_text(encoding='utf-8-sig'))
                result = await session.call_tool(request['name'], request.get('arguments', {}))
                print(result.model_dump_json())

asyncio.run(main())
