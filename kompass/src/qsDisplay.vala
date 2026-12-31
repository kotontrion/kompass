[GtkTemplate(ui = "/net/kotontrion/kompass-bar/ui/qsDisplay.ui")]
public class KompassBar.QsDisplay : Gtk.Box {
  public AstalBrightness.Brightness brightness { get; private set; }

  private Settings settings;

  [GtkChild]
  private unowned Adw.ToggleGroup theme_group;

  construct {
    this.brightness = AstalBrightness.get_default();

    this.settings = new Settings("org.gnome.desktop.interface");
    this.settings.bind("color-scheme", theme_group, "active-name", SettingsBindFlags.DEFAULT);
  }
}
