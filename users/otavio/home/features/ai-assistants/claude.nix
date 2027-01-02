{
  config,
  lib,
  pkgs,
  ...
}:
let
  notificationSound = "${pkgs.sound-theme-freedesktop}/share/sounds/freedesktop/stereo/complete.oga";

  settingsPath = "${config.programs.claude-code.configDir}/settings.json";
  # The store path home-manager would otherwise have symlinked into place.
  settingsSource = config.home.file.${settingsPath}.source;
  # Records which store path was last deployed, as a symlink so the activation
  # script can compare with readlink and never needs a shell redirection.
  deployedMarker = "${config.xdg.stateHome}/nix-config/claude-settings";

  statuslineScript = pkgs.writeShellApplication {
    name = "statusline-command";
    runtimeInputs = [
      pkgs.jq
      pkgs.git
      pkgs.coreutils
    ];
    text = builtins.readFile ./statusline-command.sh;
  };

  # Claude Code refuses `rtk git …` in a worktree-isolated subagent (cwd under
  # .claude/worktrees): its guard cannot prove where a git run behind an
  # unknown launcher lands. Drop the rewrite there and let git run plain.
  rtkHook = pkgs.writeShellApplication {
    name = "rtk-claude-hook";
    runtimeInputs = [
      pkgs.jq
      pkgs.rtk
    ];
    text = builtins.readFile ./rtk-claude-hook.sh;
  };

  notifySoundCommand = "${pkgs.pulseaudio}/bin/paplay ${notificationSound} 2>/dev/null || true";
  notifySoundHook = {
    hooks = [
      {
        type = "command";
        command = notifySoundCommand;
      }
    ];
  };

  herdrHooks = import ./herdr-hooks.nix { inherit pkgs; };

  credentialGuard = import ./credential-guard.nix { inherit pkgs; };
in
{
  home = {
    packages = with pkgs; [ sox ];
    # Claude Code rewrites settings.json in place -- /config, permission grants,
    # plugin toggles -- which a read-only store symlink forbids. Deploy a real
    # copy instead, and replace it only when the Nix-side content actually
    # changes, so edits made inside the harness survive unrelated activations.
    file.${settingsPath}.enable = false;
    activation.claudeCodeSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      if [ ! -f ${lib.escapeShellArg settingsPath} ] \
        || [ -L ${lib.escapeShellArg settingsPath} ] \
        || [ "$(readlink ${lib.escapeShellArg deployedMarker} 2>/dev/null)" \
             != ${lib.escapeShellArg settingsSource} ]; then
        run rm -f ${lib.escapeShellArg settingsPath}
        run install -Dm600 ${lib.escapeShellArg settingsSource} \
          ${lib.escapeShellArg settingsPath}
      fi
      run mkdir -p ${lib.escapeShellArg (builtins.dirOf deployedMarker)}
      run ln -sfn ${lib.escapeShellArg settingsSource} \
        ${lib.escapeShellArg deployedMarker}
    '';
  };
  programs.claude-code = {
    enable = true;
    package = pkgs.claude-code;
    settings = {
      env = {
        CLAUDE_CODE_NO_FLICKER = "1";
        CLAUDE_CODE_EXPERIMENTAL_CODE_MODE = "1";
        DISABLE_EXTRA_USAGE_COMMAND = "1";
        # The Nix wrapper sets these, but a native install in ~/.local/bin
        # does not: it updates itself and shadows the Nix build on PATH.
        DISABLE_AUTOUPDATER = "1";
        DISABLE_INSTALLATION_CHECKS = "1";
        # Run the Bash tool in bash, not the zsh login shell.
        CLAUDE_CODE_SHELL = lib.getExe pkgs.bashInteractive;
      }
      // credentialGuard.mkAgentEnv "claude";
      model = "opus";
      voiceEnabled = true;
      skipDangerousModePermissionPrompt = true;
      alwaysThinkingEnabled = true;
      awaySummaryEnabled = false;
      outputStyle = "Concise";

      # Trim unused tool schemas from every request; they ship each turn
      # whether or not the tools are used.
      disableClaudeAiConnectors = true; # Gmail/Calendar/Drive MCP tools
      disableWorkflows = true; # multi-agent orchestration
      enableArtifact = false; # claude.ai-hosted pages
      disableRemoteControl = true; # claude.ai/code driving this session
      disableAgentView = true; # claude agents, --bg, /background, the daemon
      todoFeatureEnabled = false; # the todo panel and its tool

      syncClaudeAiSkills = false;
      disableBundledSkills = true;
      skillOverrides = lib.genAttrs [
        "auto-mode-setup"
        "design"
        "init"
        "insights"
        "plugin-authoring"
        "security-review"
        "team-onboarding"
      ] (_: "off");

      includeGitInstructions = false;

      autoCompactEnabled = true;
      autoCompactWindow = 600000;
      modelSettings =
        lib.genAttrs
          [
            "claude-haiku-4-5"
            "claude-haiku-5-5"
          ]
          (_: {
            autoCompactWindow = 100000;
          });

      permissions = {
        defaultMode = "bypassPermissions";
        disableAutoMode = "disable";
        allow = [
          "Bash(find:*)"
          "Bash(ls:*)"
          "Bash(tree:*)"
          "Bash(cat:*)"
          "Bash(git config:*)"
          "Bash(git commit:*)"
          "WebFetch(domain:github.com)"
          "WebFetch(domain:mynixos.com)"
          "WebSearch"

          # .envrc is direnv config, not a secret — allow it explicitly
          # so the broader .env* deny below doesn't block it.
          "Read(**/.envrc)"
          "Edit(**/.envrc)"

          # .env.example is a non-secret template — allow it explicitly
          # so the broader .env* deny below doesn't block it.
          "Read(**/.env.example)"
          "Edit(**/.env.example)"
        ];
        deny = [
          # Drop these unused tool schemas from every request; bare names
          # remove the definition, not just block the call.
          "DesignSync"
          "NotebookEdit"
          "CronCreate"
          "CronDelete"
          "CronList"
          "EnterPlanMode"
          "ExitPlanMode"
          "PushNotification"
          "RemoteTrigger"
          "ReportFindings"
          "SendFeedback"
          "ScheduleWakeup"

          # .env files
          "Read(.env*)"
          "Edit(.env*)"
          "Bash(cat *.env*)"
          "Bash(head *.env*)"
          "Bash(tail *.env*)"
          "Bash(less *.env*)"
          "Bash(more *.env*)"

          # secrets/ directory (sops-nix)
          "Read(secrets/**)"
          "Edit(secrets/**)"
          "Read(**/secrets/**)"
          "Edit(**/secrets/**)"
          "Bash(cat *secrets/*)"
          "Bash(head *secrets/*)"
          "Bash(tail *secrets/*)"
          "Bash(less *secrets/*)"
          "Bash(more *secrets/*)"

          # common secret / private-key files
          "Read(**/*.pem)"
          "Read(**/*.key)"
          "Read(**/id_rsa)"
          "Read(**/id_ed25519)"
          "Read(~/.ssh/*.pem)"
          "Read(~/.ssh/id_rsa)"
          "Read(~/.ssh/id_ed25519)"
          "Read(//run/secrets/**)"
          "Read(//run/secrets.d/**)"
          "Edit(**/*.pem)"
          "Edit(**/*.key)"
          "Edit(**/id_rsa)"
          "Edit(**/id_ed25519)"
        ];
      };
      sandbox = {
        enabled = true;
        # nix reaches its daemon over a Unix socket, and seccomp cannot filter
        # by path, so the sockets that run commands outside are hidden instead.
        network.allowAllUnixSockets = true;
        filesystem = {
          allowWrite = [
            "~/.cache"
            "~/.local/share/rtk"
          ];
          denyRead = [
            "/run/docker.sock"
            "/run/user/1000/bus"
            "/run/user/1000/docker.sock"
            "/run/user/1000/systemd"
          ];
        };
        # Entries are Bash permission rules, so a bare "gh" matches only "gh"
        # without arguments. Matching runs after the RTK hook rewrite.
        #
        # The sandbox puts device nodes over .gitmodules, .envrc and other
        # dotfiles, which breaks git add and the evaluation of a local flake.
        excludedCommands =
          lib.concatMap
            (c: [
              c
              "rtk ${c}"
            ])
            [
              "codex *"
              "gh *"
              "git *"
              "nix build *"
              "nix develop *"
              "nix eval *"
              "nix flake *"
              "nix fmt *"
            ];
      };
      statusLine = {
        type = "command";
        command = "${pkgs.lib.getExe statuslineScript}";
      };
      attribution = {
        commit = "";
        pr = "";
      };
      hooks = {
        Notification = [ (notifySoundHook // { matcher = ""; }) ];
        SessionStart = [
          {
            matcher = "*";
            hooks = [
              {
                type = "command";
                command = "bash ${herdrHooks}/claude-hook.sh session";
                timeout = 10;
              }
            ];
          }
        ];
        PreToolUse = [
          {
            matcher = "Bash";
            hooks = [
              {
                type = "command";
                command = lib.getExe rtkHook;
              }
            ];
          }
        ];
      };

      extraKnownMarketplaces = {
        ossystems-ai-plugins = {
          source = {
            source = "github";
            repo = "OSSystems/ai-plugins";
          };
          autoUpdate = true;
        };
        claude-plugins-official = {
          source = {
            source = "github";
            repo = "anthropics/claude-plugins-official";
          };
          autoUpdate = true;
        };
        freedom-rtos = {
          source = {
            source = "github";
            repo = "FreedomVeiculosEletricos/freedom-rtos-ai";
          };
          autoUpdate = true;
        };
        anthropic-agent-skills = {
          source = {
            source = "github";
            repo = "anthropics/skills";
          };
          autoUpdate = true;
        };
      };

      enabledPlugins = {
        "ossystems-commit@ossystems-ai-plugins" = true;
        "ossystems-refactor-agent-instructions@ossystems-ai-plugins" = false;
      };
    };

    outputStyles.ASD-STE100 = ''
      ---
      name: ASD-STE100
      description: Simplified Technical English — one meaning per word, active voice, simple tenses, short sentences
      keep-coding-instructions: true
      ---

      Write all responses in Simplified Technical English, as specified by
      ASD-STE100. The goal is text that a reader with limited English can
      understand correctly on the first reading.

      ## Words

      - Give each word one meaning only. Use the same word for the same idea
        every time. Do not use synonyms for variety.
      - Prefer short, common words. Write "use", not "utilize". Write "start",
        not "initiate". Write "before", not "prior to".
      - Keep technical names, command names, file paths, option names, and code
        exactly as they are. Never simplify an identifier.
      - Do not use idioms, metaphors, slang, or humor.
      - Do not put more than three nouns together. Break long noun clusters into
        a phrase with a preposition.

      ## Sentences

      - Use the active voice. Name the actor: "The timer starts the service",
        not "The service is started".
      - Keep instructions to 20 words or less. Keep descriptive sentences to 25
        words or less.
      - Write one instruction in one sentence. Put each action in its own step.
      - Start an instruction with the verb: "Run the command", "Open the file".
      - Keep articles ("a", "the") in place. Do not write telegraphic text.
      - Use simple tenses. Avoid the perfect and progressive forms when a simple
        tense says the same thing.
      - Do not use a gerund or a participle as a noun or an adjective when a
        simple verb or a relative clause is possible.
      - Write positively. Do not use two negatives in one sentence.

      ## Text structure

      - Keep a paragraph to six sentences or less.
      - Put the most important statement first. State the result, then the
        detail.
      - Use a numbered list for a sequence of actions. Use a bulleted list for
        items with no order.
      - Use a table when you compare three or more things.
      - Write a warning or a caution before the step it applies to, never after.

      ## Engineering accuracy comes first

      Simplified English must not remove necessary information. If a fact is
      complex, divide it into more sentences. Do not delete it, and do not make
      it vague. State uncertainty in plain words: "This is not verified."
    '';
  };
}
