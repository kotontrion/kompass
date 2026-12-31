/**
 * A row with an icon, a title and a slider to control the brightness of a
 * [iface@AstalBrightness.Device]. It hides itself if the device does not exist.
 */
[GtkTemplate(ui = "/net/kotontrion/libkompass/ui/brightness-row.ui")]
public class Kompass.BrightnessRow : Gtk.ListBoxRow {
  private AstalBrightness.Device? _device = null;
  private Binding? binding = null;

  public string title { get; set; default = ""; }

  /**
   * The device to control, eg [property@AstalBrightness.Brightness:screen].
   */
  public AstalBrightness.Device? device {
    get {
      return this._device;
    }
    set {
      if (this._device == value) {
        return;
      }
      if (this.binding != null) {
        this.binding.unbind();
        this.binding = null;
      }
      this._device = value;
      if (value != null) {
        this.adjust.lower = value.subsystem == AstalBrightness.Subsystem.BACKLIGHT ? 0.01 : 0;
        this.binding = value.bind_property("brightness", this.adjust, "value",
                                           GLib.BindingFlags.BIDIRECTIONAL | GLib.BindingFlags.SYNC_CREATE);
      }
    }
  }

  [GtkChild]
  private unowned Gtk.Adjustment adjust;

  [GtkCallback]
  private uint brightness_to_state(double brightness) {
    return Kompass.IconUtils.brightness_to_state(brightness);
  }

  [GtkCallback]
  private bool has_device(uint max_brightness) {
    return max_brightness > 0;
  }
}
