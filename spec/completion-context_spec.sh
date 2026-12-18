# shellcheck shell=bash disable=all
Describe 'completion command contexts'
  # Capture the specifications passed to zsh's _arguments in each dispatch
  # context. This catches flags placed under the wrong subcommand.
  specs_for() {
    zsh -f -c '
      _arguments() {
        if [[ $1 == -C && $#route -gt 0 ]]; then
          state=args
          line=($route[1])
          shift route
        else
          print -rl -- "$@"
        fi
      }
      _describe() { :; }
      source completions/_claude >/dev/null
      case $1 in
        root) route=() ;;
        accept-program|gateway|ultrareview|purge) route=($1) ;;
        mcp-*) route=(mcp ${1#mcp-}) ;;
        *) route=(plugin $1) ;;
      esac
      _claude_code
    ' test "$1"
  }

  has_spec() {
    local -a parts
    parts=(${=1})
    specs_for "$parts[1]" | grep -F -- "$parts[2]["
  }

  root_commands() {
    zsh -f -c '
      _arguments() { state=command; }
      _describe() { print -rl -- "${commands[@]}"; }
      source completions/_claude >/dev/null
      _claude_code
    '
  }

  It 'offers purge among top-level commands'
    When call root_commands
    The output should include 'purge:'
    The status should be success
  End

  It 'offers accept-program as a command'
    When call root_commands
    The output should include 'accept-program:'
  End

  It 'accepts an optional program path'
    When call specs_for accept-program
    The output should include '1::path:_files'
    The output should include '--help['
  End

  It 'offers account switching without a value at the root'
    When call specs_for root
    The output should include '--allow-account-switch[Allow --print to resume a session started with another account or API key]'
    The output should not include '--allow-account-switch[Allow --print to resume a session started with another account or API key]:'
    The output should not include '--check['
    The output should not include '--web['
  End

  It 'requires a gateway check and keeps YAML path completion'
    When call specs_for gateway
    The output should include '--check[Run checks and exit without starting the gateway]:checks:(config)'
    The output should include ':path:_files -g "*.(yaml|yml)"'
    The output should not include '--allow-account-switch['
    The output should not include '--web['
  End

  It 'offers web as a switch for mcp add'
    When call specs_for mcp-add
    The output should include '--web[Add a connector to claude.ai]'
    The output should not include '--web[Add a connector to claude.ai]:'
    The output should not include '--check['
    The output should not include '--allow-account-switch['
  End

  It 'keeps web out of mcp add-json'
    When call specs_for mcp-add-json
    The output should include '2:json:'
    The output should not include '--web['
  End

  Describe 'listed options'
  Parameters
    'root --desktop'
    'configure --values-stdin'
    'install --marketplace'
    'list --data-size'
    'validate --profile'
    'eval --disallow-tools'
    'ultrareview --trust-workspace'
    'purge --dry-run'
    'restore-set-aside --discard'
  End

  It 'offers each option in its command context'
    When call has_spec "$1"
    The status should be success
    The output should be present
  End
  End
  It 'marks the data-size plugin argument as optional'
    When call specs_for list
    The output should include '--data-size[Measure saved plugin data (requires --json)]::plugin:'
  End

  It 'completes the documented validation profile'
    When call specs_for validate
    The output should include ':profile:(directory)'
  End

  It 'does not attach a value to the workspace trust flag'
    When call specs_for ultrareview
    The output should include '--trust-workspace[Trust the current folder for this run]'
    The output should not include '--trust-workspace[Trust the current folder for this run]:'
  End
End
