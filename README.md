# Linux System Administration Scripts

A collection of Bash scripts for Linux system administration
and automation.

## Project Objectives

This repository contains reusable tools for Linux administration,
monitoring, troubleshooting and automation.

## Supported Systems

- Debian GNU/Linux
- Ubuntu Linux

## Requirements

- Bash
- Standard GNU/Linux command-line utilities
- ShellCheck for static analysis

Some tools require systemd or additional utilities.

## Repository Structure

```text
bash/       Bash administration tools
docs/       Technical documentation
examples/   Configuration and usage examples
tests/      Automated tests
.github/    GitHub workflows and templates
```

## Available Scripts

Scripts will be documented here as they are validated.

## Installation

Clone the repository:

```bash
git clone git@github.com:noamhdezg/scripts.git
cd scripts
```

## Usage

Review each script and its documentation before execution.

Make scripts executable when necessary:

```bash
chmod +x bash/script-name.sh
```

Execute:

```bash
./bash/script-name.sh
```

## Validation

Check Bash syntax:

```bash
bash -n bash/script-name.sh
```

Run ShellCheck:

```bash
shellcheck -s bash bash/script-name.sh
```

## Security

Never commit passwords, private keys, tokens, personal logs
or backup archives.

Review scripts before running them with elevated privileges.

## License

MIT License.
