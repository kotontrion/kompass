namespace KompassGreeter.Users {
private const Posix.uid_t MIN_UID = 1000;
private const Posix.uid_t MAX_UID = 60513;

public string[] list() {
  string[] users = {};

  Posix.setpwent();
  unowned Posix.Passwd? entry;
  while ((entry = Posix.getpwent()) != null) {
    if (entry.pw_uid < MIN_UID || entry.pw_uid > MAX_UID) {
      continue;
    }
    var shell = Path.get_basename(entry.pw_shell);
    if (shell == "nologin" || shell == "false" || entry.pw_name in users) {
      continue;
    }
    users += entry.pw_name;
  }
  Posix.endpwent();

  return users;
}
}
