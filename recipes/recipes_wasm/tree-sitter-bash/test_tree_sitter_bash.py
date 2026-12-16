import pytest
import textwrap
from tree_sitter import Language, Parser

def test_tree_sitter_bash():
    """Test that tree-sitter-bash can parse Bash code correctly."""
    import tree_sitter_bash

    BASH_LANGUAGE = Language(tree_sitter_bash.language())
    parser = Parser(BASH_LANGUAGE)

    code = bytes(
        textwrap.dedent(
            """
        foo() {
            if bar; then
                baz
            fi
        }
        """
        ),
        "utf-8",
    )
    tree = parser.parse(code)
    root_node = tree.root_node

    assert str(root_node) == (
        "(program "
        "(function_definition "
        "name: (word) "
        "body: (compound_statement "
        "(if_statement "
        "condition: (command "
        "name: (command_name (word))) "
        "(command "
        "name: (command_name (word)))))))"
    )
