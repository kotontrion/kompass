namespace Kompass {
/**
 * Card showing the time, a user and the current step of an authentication.
 *
 * It does not authenticate anything by itself. Set the prompt properties according to
 * the state of the authentication and handle [signal@Kompass.LoginCard::submit].
 */
[GtkTemplate(ui = "/net/kotontrion/libkompass/ui/login-card.ui")]
public class LoginCard : Gtk.Box {
  private uint clock_interval = 0;
  private string default_visible_placeholder;
  private string default_secret_placeholder;

  [GtkChild]
  private unowned Gtk.Label time;
  [GtkChild]
  private unowned Gtk.Label date;
  [GtkChild]
  private unowned Gtk.Box user_area;
  [GtkChild]
  private unowned Gtk.Label user;
  [GtkChild]
  private unowned Gtk.Label status;
  [GtkChild]
  private unowned Gtk.Entry visible_input;
  [GtkChild]
  private unowned Gtk.PasswordEntry secret_input;
  [GtkChild]
  private unowned Gtk.Button submit_button;

  /** Name of the user that is being authenticated. */
  public string username { get; set; default = ""; }

  /** Message shown above the prompt. */
  public string message { get; set; default = ""; }

  /** Whether the message is styled as an error. */
  public bool message_is_error { get; set; default = true; }

  /** Whether an input is currently requested. */
  public bool prompt_visible { get; set; default = false; }

  /** Whether the requested input must be hidden. */
  public bool prompt_secret { get; set; default = true; }

  /** Placeholder of the input, null to use the default one. */
  public string? prompt_text { get; set; default = null; }

  /** Whether the user can interact with the prompt and the button. */
  public bool input_enabled { get; set; default = true; }

  /** Label of the submit button. */
  public string button_label { get; set; default = ""; }

  private Gtk.Widget? _user_widget = null;

  /** Widget shown instead of the username, for example to select a user. */
  public Gtk.Widget? user_widget {
    get {
      return this._user_widget;
    }
    set {
      if (this._user_widget == value) {
        return;
      }
      if (this._user_widget != null) {
        this.user_area.remove(this._user_widget);
      }
      this._user_widget = value;
      if (value != null) {
        this.user_area.append(value);
      }
      this.user.visible = value == null;
    }
  }

  /**
   * Emitted when the user confirms the prompt, or presses the button while no input
   * is requested. In the latter case the response is empty.
   */
  public signal void submit(string response);

  [GtkCallback]
  private void on_submit() {
    var response = "";
    if (this.prompt_visible) {
      response = this.prompt_secret ? this.secret_input.text : this.visible_input.text;
    }
    this.secret_input.text = "";
    this.visible_input.text = "";
    this.submit(response);
  }

  private void update_message() {
    this.status.label = this.message;
    if (this.message_is_error) {
      this.status.add_css_class("error");
    } else {
      this.status.remove_css_class("error");
    }
  }

  private void update_prompt() {
    this.visible_input.placeholder_text = this.prompt_text ?? this.default_visible_placeholder;
    this.secret_input.placeholder_text = this.prompt_text ?? this.default_secret_placeholder;
    this.visible_input.visible = this.prompt_visible && !this.prompt_secret;
    this.secret_input.visible = this.prompt_visible && this.prompt_secret;

    this.visible_input.sensitive = this.input_enabled;
    this.secret_input.sensitive = this.input_enabled;
    this.submit_button.sensitive = this.input_enabled;

    this.focus_input();
  }

  private void focus_input() {
    if (!this.input_enabled || !this.get_mapped()) {
      return;
    }
    if (!this.prompt_visible) {
      this.submit_button.grab_focus();
    } else if (this.prompt_secret) {
      this.secret_input.grab_focus();
    } else {
      this.visible_input.grab_focus();
    }
  }

  /** Focuses the prompt, or the button if no input is requested. */
  public override bool grab_focus() {
    this.focus_input();
    return true;
  }

  private void update_clock() {
    var now = new GLib.DateTime.now_local();
    this.time.label = now.format("%H:%M");
    this.date.label = now.format("%A, %d %B");
  }

  construct {
    this.default_visible_placeholder = this.visible_input.placeholder_text;
    this.default_secret_placeholder = this.secret_input.placeholder_text;

    this.notify["message"].connect(() => this.update_message());
    this.notify["message-is-error"].connect(() => this.update_message());
    this.notify["prompt-visible"].connect(() => this.update_prompt());
    this.notify["prompt-secret"].connect(() => this.update_prompt());
    this.notify["prompt-text"].connect(() => this.update_prompt());
    this.notify["input-enabled"].connect(() => this.update_prompt());
    this.map.connect_after(() => this.focus_input());

    this.clock_interval = GLib.Timeout.add(15000, () => {
        this.update_clock();
        return GLib.Source.CONTINUE;
      });

    this.update_message();
    this.update_prompt();
    this.update_clock();
  }

  public override void dispose() {
    if (this.clock_interval != 0) {
      GLib.Source.remove(this.clock_interval);
      this.clock_interval = 0;
    }
    base.dispose();
  }
}
}
