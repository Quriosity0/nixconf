{ lib, inputs, pkgs, ... }:

{
  imports = [
    inputs.nixcord.homeModules.nixcord
  ];

  programs.nixcord = {
    enable = true;
    discord.enable = false;
    discord.phoenix = {
      enable = true;
      sunbird = {
        enable = true;
        config = {
          plugins = {
            always-expand-roles.enable = true;
            anonymise-file-names.enable = true;
            blur-nsfw.enable = true;
            call-timer.enable = true;
            clear-urls.enable = true;
            desktop-themes.enable = true;
            disable-call-idle.enable = true;
            double-click-voice-channel.enable = true;
            fakenitro.enable = true;
            fix-embeds.enable = true;
            font-changer.enable = true;
            game-activity-toggle.enable = true;
            gif-provider-switcher.enable = true;
            member-count.enable = true;
            message-logger.enable = true;
            native-titlebar.enable = true;
            new-guild-settings.enable = true;
            no-ads.enable = true;
            no-f1.enable = true;
            no-profile-themes.enable = true;
            no-reply-mention.enable = true;
            no-telemetry.enable = true;
            platform-indicators.enable = true;
            quick-delete.enable = true;
            relationship-notifier.enable = true;
            scroll-speed-fix.enable = true;
            send-and-forget.enable = true;
            session-notifier.enable = true;
            show-me-your-name.enable = true;
            show-timeout-duration.enable = true;
            silent-message-toggle.enable = true;
            silent-typing.enable = true;
            spotify-tweaks.enable = true;
            valid-user.enable = true;
            view-icons.enable = true;
            voice-indicator.enable = true;
          };
        };
      };
    };
  };
}
