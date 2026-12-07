import unittest
from types import SimpleNamespace

from query_fabric_mcp import mock_response, select_question_tool


def make_tool(name: str, properties: dict):
    return SimpleNamespace(
        name=name,
        inputSchema={"properties": properties},
    )


class DemoToolSelectionTests(unittest.TestCase):
    def test_selects_the_only_question_tool_not_an_unrelated_tool(self):
        question_tool = make_tool("ask_data_agent", {"user_query": {"type": "string"}})
        unrelated_tool = make_tool("get_status", {"move_id": {"type": "string"}})

        selected, argument = select_question_tool([unrelated_tool, question_tool])

        self.assertEqual(selected.name, "ask_data_agent")
        self.assertEqual(argument, "user_query")

    def test_requires_explicit_choice_when_multiple_question_tools_exist(self):
        tools = [
            make_tool("ask_sales", {"question": {"type": "string"}}),
            make_tool("ask_operations", {"query": {"type": "string"}}),
        ]

        with self.assertRaisesRegex(RuntimeError, "--tool-name"):
            select_question_tool(tools)

        selected, argument = select_question_tool(tools, "ask_operations")
        self.assertEqual(selected.name, "ask_operations")
        self.assertEqual(argument, "query")

    def test_rejects_single_argument_tools_without_question_semantics(self):
        tool = make_tool("update_move", {"move_id": {"type": "string"}})

        with self.assertRaisesRegex(RuntimeError, "question/query/prompt"):
            select_question_tool([tool])

    def test_mock_response_uses_the_importable_synthetic_dataset(self):
        response = mock_response("Which moves need attention today?")

        self.assertEqual(len(response["result"]), 4)
        self.assertEqual(response["result"][0]["move_id"], "M-1042")
        self.assertEqual(response["source"], "synthetic workshop data")


if __name__ == "__main__":
    unittest.main()
