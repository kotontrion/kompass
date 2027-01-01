namespace KompassGreeter {
public errordomain LoginError {
  REJECTED,
  FAILED,
  SUPERSEDED
}

public enum LoginState {
  IDLE,
  WAITING,
  PROMPT,
  STARTING
}

public class Login : Object {
  private const uint FIRST_REPLY_TIMEOUT = 10;

  public string username { get; private set; default = ""; }
  public Session? session { get; set; default = null; }
  public LoginState state { get; private set; default = LoginState.IDLE; }

  public string message { get; private set; default = ""; }
  public bool message_is_error { get; private set; default = false; }
  public string? prompt_text { get; private set; default = null; }
  public bool prompt_secret { get; private set; default = true; }

  public bool auto_start { get; set; default = false; }

  public signal void started();

  private uint current_attempt = 0;
  private uint reply_timeout = 0;
  private bool answered = false;
  private string? pending_response = null;
  private SourceFunc? resume_prompt = null;

  public void begin() {
    if (state == LoginState.IDLE) {
      show_message("", false);
      run.begin();
    }
  }

  public void select_user(string name) {
    if (name == username || (state != LoginState.IDLE && state != LoginState.PROMPT)) {
      return;
    }
    abandon_attempt();
    username = name;
    show_message("", false);
    if (auto_start) {
      begin();
    }
  }

  public void respond(string response) {
    if (state != LoginState.PROMPT) {
      return;
    }
    answered = true;
    state = LoginState.WAITING;
    show_message(_("Checking credentials…"), false);
    pending_response = response;
    wake_prompt();
  }

  public void show_message(string text, bool is_error) {
    message_is_error = is_error;
    message = text;
  }

  private async void authenticate(uint attempt) throws Error {
    yield new AstalGreet.CancelSession().send();
    check_attempt(attempt);

    string? pam_error = null;
    var response = yield new AstalGreet.CreateSession(username).send();

    while (!(response is AstalGreet.Success)) {
      check_attempt(attempt);

      var error = response as AstalGreet.Error;
      if (error != null) {
        if (error.error_type == AstalGreet.Error.Type.AUTH_ERROR) {
          throw new LoginError.REJECTED(pam_error ?? _("Login failed"));
        }
        throw new LoginError.FAILED(error.description);
      }

      var auth = (AstalGreet.AuthMessage)response;
      string? answer = null;
      switch (auth.message_type) {
        case AstalGreet.AuthMessage.Type.VISIBLE:
        case AstalGreet.AuthMessage.Type.SECRET:
          answer = yield prompt(
            attempt,
            prompt_label(auth.message),
            auth.message_type == AstalGreet.AuthMessage.Type.SECRET
          );
          break;

        case AstalGreet.AuthMessage.Type.ERROR:
          pam_error = auth.message;
          notify_user(attempt, auth.message, true);
          break;

        case AstalGreet.AuthMessage.Type.INFO:
          notify_user(attempt, auth.message, false);
          break;
      }
      response = yield new AstalGreet.PostAuthMessage(answer).send();
    }
  }

  private async void start_session(Session session) throws Error {
    var request = new AstalGreet.StartSession(session.command, session.environment);
    var error = (yield request.send()) as AstalGreet.Error;
    if (error != null) {
      throw new LoginError.FAILED(error.description);
    }
  }

  private static string? prompt_label(string message) {
    var label = message.strip();
    if (label.has_suffix(":")) {
      label = label.substring(0, label.length - 1).strip();
    }
    return label == "" ? null : label;
  }

  private async string prompt(uint attempt, string? text, bool secret) throws LoginError {
    check_attempt(attempt);
    clear_reply_timeout();
    if (answered && message == _("Checking credentials…")) {
      show_message("", false);
    }
    prompt_text = text;
    prompt_secret = secret;
    resume_prompt = prompt.callback;
    state = LoginState.PROMPT;
    yield;
    check_attempt(attempt);
    return (owned)pending_response;
  }

  private void notify_user(uint attempt, string text, bool is_error) throws LoginError {
    check_attempt(attempt);
    clear_reply_timeout();
    show_message(text, is_error);
  }

  private void check_attempt(uint attempt) throws LoginError {
    if (attempt != current_attempt) {
      throw new LoginError.SUPERSEDED("superseded by a newer attempt");
    }
  }

  private async void run() {
    var attempt = ++current_attempt;
    answered = false;

    if (username == "") {
      show_message(_("No users found"), true);
      return;
    }

    state = LoginState.WAITING;
    reply_timeout = Timeout.add_seconds(FIRST_REPLY_TIMEOUT, () => {
      reply_timeout = 0;
      abandon_attempt();
      show_message(_("The login service does not respond"), true);
      return Source.REMOVE;
    });

    try {
      yield authenticate(attempt);
      check_attempt(attempt);
      clear_reply_timeout();

      if (session == null) {
        throw new LoginError.FAILED(_("No session available"));
      }
      state = LoginState.STARTING;
      yield start_session(session);
      started();
    } catch (LoginError.SUPERSEDED e) {
      return;
    } catch (Error e) {
      if (attempt != current_attempt) {
        return;
      }
      var retry = auto_start && e is LoginError.REJECTED && answered;
      abandon_attempt();
      show_message(e.message, true);
      if (retry) {
        run.begin();
      }
    }
  }

  private void abandon_attempt() {
    current_attempt++;
    clear_reply_timeout();
    state = LoginState.IDLE;
    wake_prompt();
  }

  private void wake_prompt() {
    if (resume_prompt != null) {
      SourceFunc resume = (owned)resume_prompt;
      resume_prompt = null;
      Idle.add((owned)resume);
    }
  }

  private void clear_reply_timeout() {
    if (reply_timeout != 0) {
      Source.remove(reply_timeout);
      reply_timeout = 0;
    }
  }
}
}
