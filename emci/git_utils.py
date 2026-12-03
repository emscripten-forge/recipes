import subprocess
import os
import json
from contextlib import contextmanager
import sys
from pathlib import Path

def find_files_with_changes(old, new):
    # `origin/emscripten-6x...HEAD` shows the unique files changed in HEAD
    # and ignores changes in origin/emscripten-6x after the branch split
    cmd = ["git", "diff", "--name-only", f"{old}...{new}"]
    result = subprocess.run(
        cmd,
        shell=False,
        check=True,
        capture_output=True,
    )
    output_str = result.stdout.decode()
    error_str = result.stderr.decode()
    if len(error_str):
        print(error_str)

    files_with_changes = output_str.splitlines()

    return files_with_changes

def set_git_user(user, email):
    subprocess.check_output(['git', 'config', '--global', 'user.email', email])
    subprocess.check_output(['git', 'config', '--global', 'user.name', user])



@contextmanager
def github_user_ctx(user, email, bypass=False):

    if not bypass:

        current_user_email = subprocess.check_output(['git', 'config', '--get', 'user.email']).decode('utf-8').strip()
        current_user_name = subprocess.check_output(['git', 'config', '--get', 'user.name']).decode('utf-8').strip()

        # set  new user
        set_git_user(user, email)

    try:
        yield
    finally:
        if not bypass:
            # restore user
            subprocess.check_output(['git', 'config', '--global', 'user.email', current_user_email])
            subprocess.check_output(['git', 'config', '--global', 'user.name', current_user_name])


@contextmanager
def bot_github_user_ctx(bypass=False):
    with github_user_ctx('emscripten-forge-bot', 'emscripten-forge-bot@users.noreply.github.com', bypass=bypass):
        yield

def set_bot_user():
    set_git_user('emscripten-forge-bot', 'emscripten-forge-bot@users.noreply.github.com')


def get_current_branch_name():
    return subprocess.check_output(['git', 'rev-parse', '--abbrev-ref', 'HEAD']).decode('utf-8').strip()


@contextmanager
def git_branch_ctx(new_branch_name, stash_current=True,  auto_delete=None, new_branch=True):

    old_branch_name = get_current_branch_name()
    if auto_delete is None:
        if new_branch:
            auto_delete = True
        else:
            auto_delete = False

    #  stash current changes and check return code
    stashed_successfully = False
    if stash_current:

        out = subprocess.run(['git', 'stash'], check=False)
        if out.returncode == 0:
            stashed_successfully = True

    if new_branch:
        subprocess.check_output(['git', 'checkout', '-b', new_branch_name])
    else:
        subprocess.check_output(['git', 'checkout', new_branch_name])


    try:
        yield
    finally:
        subprocess.check_output(['git', 'checkout', old_branch_name, "--force"])

        # unstash changes
        if stash_current and stashed_successfully:
            print("Popping stashed changes...")
            out = subprocess.run(['git', 'stash', 'pop'], check=False,
                                  stdout=sys.stdout,
                                  stderr=sys.stderr,
                                 )
            if out.returncode != 0:
                print("Warning: git stash pop failed")



        if auto_delete:
            subprocess.check_output(['git', 'branch', '-D', new_branch_name])


def automerge_is_enabled(pr):
    """Check if automerge is enabled for a specific PR."""
    labels = json.loads(subprocess.check_output(['gh', 'pr', 'view', str(pr), '--json', 'labels']).decode('utf-8'))['labels']

    return 'Automerge' in [label['name'] for label in labels]


def make_pr(
    paths,
    pr_title,
    target_branch_name,
    branch_name,
    pr_body="Beep-boop-beep! Whistle-whistle-woo!",
    labels=None,
):
    """
    Stage paths, commit, push branch_name, and open a PR against target_branch_name.

    paths: one path or an iterable of paths to git-add.
    labels: optional iterable of label names; omitted means no --label flags.
    Returns True if a PR was created, False if there was nothing to commit.
    """
    if isinstance(paths, (str, os.PathLike)):
        path_args = [str(paths)]
    else:
        path_args = [str(p) for p in paths]

    subprocess.check_output(["git", "add", *path_args])
    staged = (
        subprocess.check_output(["git", "diff", "--cached", "--name-only"])
        .decode("utf-8")
        .strip()
    )
    if not staged:
        print("No staged changes; skipping PR")
        return False

    subprocess.check_output(["git", "commit", "-m", pr_title])
    subprocess.check_output(
        ["git", "push", "-u", "origin", branch_name, "--force"]
    )

    subprocess.check_call(
        ["gh", "repo", "set-default", "emscripten-forge/recipes"],
        cwd=os.getcwd(),
    )

    args = [
        "gh", "pr", "create",
        "-B", target_branch_name,
        "--title", pr_title,
        "--body", pr_body,
    ]
    if labels:
        for label in labels:
            args.extend(["--label", label])

    if target_branch_name == "emscripten-4x":
        args.extend(["--label", "4x"])

    if target_branch_name == "emscripten-6x":
        args.extend(["--label", "6x"])

    subprocess.check_call(args, cwd=os.getcwd())
    return True


def make_pr_for_recipe(recipe_dir, pr_title, target_branch_name, branch_name, automerge):

    # git commit
    subprocess.check_output(['git', 'add', recipe_dir])
    subprocess.check_output(['git', 'commit', '-m', pr_title])
    subprocess.check_output(['git', 'push', '-u', 'origin', branch_name, "--force"])

    # gh set default repo
    subprocess.check_call(['gh', 'repo', 'set-default', 'emscripten-forge/recipes'], cwd=os.getcwd())


    args = ['gh', 'pr', 'create',
            '-B', target_branch_name,
            '--title', pr_title, '--body', 'Beep-boop-beep! Whistle-whistle-woo!'
    ]

    args.extend(['--label', 'Automerge' if automerge else 'Needs Tests'])

    if target_branch_name == "emscripten-6x":
        args.extend(["--label", "6x"])
        if Path(recipe_dir).parent.name == "recipes_emscripten":
            args.extend(["--label", "needs-migration"])
    else:
        if target_branch_name == "emscripten-4x":
            args.extend(["--label", "4x"])

    # call gh to create a PR
    subprocess.check_call(args, cwd=os.getcwd())
