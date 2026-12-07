import argparse
import asyncio
import csv
import json
from pathlib import Path


def load_sample_moves() -> list[dict[str, str]]:
    data_path = Path(__file__).parent / "data" / "sample_moves.csv"
    with data_path.open(newline="", encoding="utf-8") as data_file:
        return list(csv.DictReader(data_file))


def mock_response(question: str) -> dict:
    return {
        "source": "synthetic workshop data",
        "question": question,
        "result": load_sample_moves(),
        "note": "This response is not from Azure or Microsoft Fabric.",
    }


def select_question_tool(tools, requested_name: str | None = None):
    matching_tools = []
    available_names = [tool.name for tool in tools]

    for tool in tools:
        if requested_name and tool.name != requested_name:
            continue

        properties = tool.inputSchema.get("properties", {})
        question_keys = [
            key
            for key in properties
            if any(word in key.lower() for word in ("question", "query", "prompt"))
        ]
        if question_keys:
            matching_tools.append((tool, question_keys[0]))

    if len(matching_tools) == 1:
        return matching_tools[0]
    if len(matching_tools) > 1:
        names = ", ".join(tool.name for tool, _ in matching_tools)
        raise RuntimeError(
            f"Multiple question tools are available ({names}); choose one with --tool-name."
        )

    if requested_name:
        raise RuntimeError(
            f"Tool '{requested_name}' is unavailable or has no question/query/prompt input. "
            f"Available tools: {', '.join(available_names)}"
        )
    raise RuntimeError(
        "No tool exposes a question/query/prompt input. "
        f"Available tools: {', '.join(available_names)}"
    )


async def query_fabric(
    workspace_id: str,
    data_agent_id: str,
    question: str,
    requested_tool_name: str | None = None,
) -> str:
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

            tool, argument = select_question_tool(tools.tools, requested_tool_name)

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
        "--tool-name",
        help="Explicitly choose a question/query/prompt tool when the agent exposes more than one",
    )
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
        query_fabric(
            args.workspace_id,
            args.data_agent_id,
            args.question,
            args.tool_name,
        )
    )
    print(answer)


if __name__ == "__main__":
    main()
