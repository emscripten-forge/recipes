// Dynamic library loading must be synchronous: the default __dlopen_js
// wrapper goes through Asyncify.handleAsync, which suspends even when the
// library is loaded synchronously.  Force synchronous loading and let
// Asyncify.handleAsync return immediately when the callback does not return
// a Promise.
if (typeof Asyncify !== "undefined" && typeof dlopenInternal === "function") {
  dlopenInternal = function (handle, jsflags) {
    var filename = UTF8ToString((handle >>> 0) + 36);
    var flags = HEAP32[((handle >>> 0) + 4) >>> 2];
    filename = PATH.normalize(filename);
    var combinedFlags = {global: true, nodelete: true, loadAsync: false};
    try {
      return loadDynamicLibrary(filename, combinedFlags, null, handle);
    } catch (e) {
      dlSetError("could not load dynamic lib: " + filename + "\n" + e);
      return 0;
    }
  };
  Asyncify.handleAsync = function (startAsync) {
    var result = startAsync();
    if (result && typeof result.then === "function") {
      return Asyncify.handleSleep(function (wakeUp) {
        result.then(wakeUp);
      });
    }
    return result;
  };
}
