import argparse
import asyncio
import json


MOCK_MOVES = [
    {
        "move_id": "M-1042",
        "status": "At risk",
        "destination": "Atlanta, GA",
        "reason": "Destination delivery window is not confirmed",
    },
    {
        "move_id": "M-1178",
        "status": "At risk",
        "destination": "Jacksonville, FL",
        "reason": "Carrier milestone is delayed",
    },
]


def mock_response(question: str) -> dict:
    return {
        "source": "synthetic workshop data",
        "question": question,
        "result": MOCK_MOVES,
        "note": "This response is not from Azure or Microsoft Fabric.",
    }


async def query_fabric(workspace_id: str, data_agent_id: str, question: str) -> str:
    from azure.identity import AzureCliCredential
    from mcp import ClientSession
    from mcp.client.streamable_http import streamablehttp_client

    mcp_url = (
        f"https://api.fabric.microsoft.com/v1/mcp/workspaces/{workspace_id}"
        f"/dataagents/{data_agent_id}/agent"
    )
    credential = AzureCliCredential()
    token = credential.get_token("https://api.fabric.microsoft.com/.default")
    headers = {"Authorization": f"Bearer {token.token}"}

    async with streamablehttp_client(mcp_url, headers=headers) as (
        read_stream,
        write_stream,
        _,
    ):
        async with ClientSession(read_stream, write_stream) as session:
            await session.initialize()
            tools = await session.list_tools()

            if not tools.tools:
                raise RuntimeError("The MCP server did not expose any tools.")

            tool = tools.tools[0]
            properties = tool.inputSchema.get("properties", {})
            question_keys = [
                key
                for key in properties
                if "question" in key.lower() or "query" in key.lower() or "prompt" in key.lower()
            ]
            if question_keys:
                argument = question_keys[0]
            elif len(properties) == 1:
                argument = next(iter(properties))
            else:
                raise RuntimeError(
                    f"Could not identify the question argument. Tool schema: {tool.inputSchema}"
                )

            result = await session.call_tool(tool.name, {argument: question})
            parts = []
            for item in result.content:
                text = getattr(item, "text", None)
                if text is not None:
                    parts.append(text)
                else:
                    parts.append(str(item))
            return "\n".join(parts)


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Run a synthetic or live Microsoft Fabric data-agent MCP query."
    )
    parser.add_argument("--mock", action="store_true", help="Use synthetic local data")
    parser.add_argument("--workspace-id", help="Fabric workspace ID")
    parser.add_argument("--data-agent-id", help="Published Fabric data-agent ID")
    parser.add_argument(
        "--question",
        default="Which moves need attention today?",
        help="Question to ask the data agent",
    )
    args = parser.parse_args()

    if args.mock:
        print(json.dumps(mock_response(args.question), indent=2))
        return

    if not args.workspace_id or not args.data_agent_id:
        parser.error(
            "Live mode requires --workspace-id and --data-agent-id, or use --mock."
        )

    answer = asyncio.run(
        query_fabric(args.workspace_id, args.data_agent_id, args.question)
    )
    print(answer)


if __name__ == "__main__":
    main()
