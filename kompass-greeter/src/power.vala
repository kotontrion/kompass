namespace KompassGreeter.Power {
/** Calls one of the power methods of logind: Suspend, Reboot or PowerOff. */
public async void request(string method) throws Error {
  var bus = yield Bus.get(BusType.SYSTEM);
  yield bus.call(
    "org.freedesktop.login1",
    "/org/freedesktop/login1",
    "org.freedesktop.login1.Manager",
    method,
    new Variant("(b)", false),
    null,
    DBusCallFlags.NONE,
    -1
  );
}
}
