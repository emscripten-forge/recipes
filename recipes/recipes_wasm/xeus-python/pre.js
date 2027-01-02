// pyjs uses JavaScript Promise Integration (JSPI) when the browser exposes
// WebAssembly.promising/WebAssembly.Suspending.  This kernel is built with
// Asyncify, which wraps wasm exports in JavaScript functions; JSPI cannot
// wrap those, and JSPI stack switching is incompatible with Asyncify.
// Hiding JSPI before pyjs initializes makes pyjs use its synchronous path.
if (typeof WebAssembly !== "undefined") {
  WebAssembly.promising = undefined;
  WebAssembly.Suspending = undefined;
}
