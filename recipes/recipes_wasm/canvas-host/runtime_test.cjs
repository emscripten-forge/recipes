// Plays the notebook page for canvas-host's worker side. It joins the BroadcastChannels the
// library opens and drives the real library through attach, ready, register, events, resize,
// binary sends and stop, checking what each EM_JS helper reads and writes.
// usage: node runtime_test.cjs <module.js>
"use strict";
const path = require("node:path");

const wait = ms => new Promise(resolve => setTimeout(resolve, ms));
const id = "harness";
const infoName = `__canvas_host_info_${id}`;
const canvasName = `__canvas_host_canvas_${id}`;

(async () => {
    const m = await require(path.resolve(process.argv[2]))();
    const text = ptr => m.UTF8ToString(Number(ptr)); // wasm64 returns pointers as BigInt
    const failures = [];
    const check = (what, ok, detail = "") => {
        console.log(`${ok ? "ok  " : "FAIL"}  ${what}${ok ? "" : "   <- " + detail}`);
        if (!ok) failures.push(what);
    };
    const step = async (what, body) => {
        try {
            await body();
        } catch (error) {
            check(what, false, String(error.message || error).split("\n")[0]);
        }
    };
    const pageChannels = [];
    const join = (name, onMessage) => {
        const channel = new BroadcastChannel(name);
        if (onMessage) channel.onmessage = event => onMessage(event.data);
        pageChannels.push(channel);
        return channel;
    };

    let owner;
    await step("attach_worker", async () => {
        const error = text(m._h_attach());
        const info = globalThis[infoName];
        check("attach_worker installs the status listener", error === "" && !!info, error);
        owner = info.owner;
    });
    if (!owner) return finish();

    const status = join(`canvas-host-status-${owner}`);
    const control = [];
    join(`canvas-host-control-${owner}`, message => control.push(message));

    await step("ready before the page reports", async () => {
        check("not ready before the page reports", m._h_ready() === 0);
    });

    await step("status messages", async () => {
        status.postMessage({ type: "ready", target: id, width: 640, height: 400, dpr: 2 });
        await wait(40);
        check("not ready until the canvas is transferred", m._h_ready() === 0);
        globalThis[canvasName] = { width: 640, height: 400 }; // storeAsGlobal(offscreen, name)
        check("ready once the page reported and transferred", m._h_ready() === 1);
    });

    await step("pixel size and dpr", async () => {
        check("pixel size is read through the int* out parameter",
            m._h_pixel_width() === 640 && m._h_pixel_height() === 400,
            `${m._h_pixel_width()} x ${m._h_pixel_height()}`);
        check("device pixel ratio", m._h_dpr() === 2, String(m._h_dpr()));
    });

    await step("register_canvas", async () => {
        const error = text(m._h_register());
        const registry = m.GL.offscreenCanvases;
        check("register_canvas fills Module.GL.offscreenCanvases",
            error === "" && registry.canvas === globalThis[canvasName] && registry[id] === globalThis[canvasName], error);
    });

    await step("input events", async () => {
        const error = text(m._h_start_events());
        check("start_events installs the event queue", error === "", error);
        const events = join(`canvas-host-events-${owner}`);
        events.postMessage({ type: "pointermove", target: "another-canvas", deviceX: 1, deviceY: 1 });
        events.postMessage({ type: "pointermove", target: id, deviceX: 12, deviceY: 34 });
        await wait(40);
        const line = text(m._h_poll_event());
        let event = {};
        try { event = JSON.parse(line); } catch (_) {}
        check("poll_event returns the event for this canvas",
            event.type === "pointermove" && event.deviceX === 12 && event.deviceY === 34, line);
        check("the other canvas's event was dropped", text(m._h_poll_event()) === "");
    });

    await step("sync_size", async () => {
        const error = text(m._h_sync_size(800, 500));
        await wait(40);
        const resize = control.find(message => message.type === "resize") || {};
        check("sync_size posts a resize control message",
            error === "" && resize.width === 800 && resize.height === 500 && resize.dpr === 2 && resize.target === id,
            error || JSON.stringify(resize));
    });

    await step("binary control messages", async () => {
        const same = (message, size, fill) =>
            message.data instanceof Uint8Array && message.data.length === size &&
            message.data.every((byte, i) => byte === ((fill + i) & 255));
        const brief = value => JSON.stringify(value, (_, v) => (v instanceof Uint8Array ? `bytes(${v.length})` : v));

        // Without a direct port a payload crosses the control BroadcastChannel.
        control.length = 0;
        check("try_send_binary reports a send", m._h_send_binary(0, 300, 7) === 1);
        check("an empty payload is a send too", m._h_send_binary(0, 0, 0) === 1);
        await wait(40);
        const plots = control.filter(message => message.type === "plot");
        check("the payload arrives as message.data, with the canvas as target",
            plots.length === 2 && plots[0].target === id && same(plots[0], 300, 7) && same(plots[1], 0, 0),
            brief(plots));

        // The page offers a MessagePort: xeus' storeAsGlobal puts it in a global, then the page
        // reports ready with the control type the port carries.
        const { port1, port2 } = new MessageChannel();
        pageChannels.push(port1);
        const direct = [];
        port1.onmessage = event => direct.push(event.data);
        const portName = `__canvas_host_direct_${owner}`;
        globalThis[portName] = port2;
        status.postMessage({
            type: "ready", target: id, directType: "direct", recycle: true,
            limits: { inflightBuffers: 2, inflightBytes: 1024, poolBuffers: 4, poolBytes: 4096 }
        });
        await wait(40);
        const flow = globalThis[infoName].flow;
        check("the status listener takes the port and enables flow control",
            globalThis[portName] === undefined && !!globalThis[infoName].direct && !!flow);

        control.length = 0;
        const sent = [1, 2, 3].map(fill => m._h_send_binary(1, 64, fill));
        m._h_send_binary(0, 4, 1);
        await wait(40);
        check("two buffers fit the window, the third reports full", sent.join() === "1,1,0", sent.join());
        check("direct payloads arrive on the port with their bytes",
            direct.length === 2 && direct.every(message => message.type === "direct") &&
            same(direct[0], 64, 1) && same(direct[1], 64, 2), brief(direct));
        check("other control types still use the broadcast channel",
            control.length === 1 && control[0].type === "plot" && same(control[0], 4, 1), brief(control));

        // The page hands each buffer back once it is done: the window reopens and the kernel
        // keeps the buffer for the next payload of that size.
        for (const message of direct.splice(0)) port1.postMessage(message.data.buffer, [message.data.buffer]);
        await wait(40);
        check("returned buffers reopen the window and are pooled",
            flow.pending.length === 0 && flow.bytes === 0 && flow.pool.length === 2 && flow.pooled === 128,
            JSON.stringify({ pending: flow.pending, bytes: flow.bytes, pool: flow.pool.length, pooled: flow.pooled }));
        check("a payload after the credit returns is sent", m._h_send_binary(1, 64, 9) === 1);
        await wait(40);
        check("it reuses a pooled buffer", flow.pool.length === 1 && direct.length === 1 && same(direct[0], 64, 9),
            brief(direct));

        for (const message of direct.splice(0)) port1.postMessage(message.data.buffer, [message.data.buffer]);
        await wait(40);
        const large = [m._h_send_binary(1, 2048, 5), m._h_send_binary(1, 8, 5)];
        check("a payload over the byte budget travels alone", large.join() === "1,0", large.join());
    });

    await step("error reporting", async () => {
        status.postMessage({ type: "error", target: id, message: "boom" });
        await wait(40);
        check("has_error / error read the reported error through the char* out parameter",
            m._h_has_error() === 1 && text(m._h_error()) === "boom", `${m._h_has_error()} ${text(m._h_error())}`);
    });

    await step("stop", async () => {
        m._h_stop();
        await wait(40);
        check("stop posts the stop control message", control.some(message => message.type === "stop"));
        check("stop removes the info object, the canvas global and the registry entries",
            globalThis[infoName] === undefined && globalThis[canvasName] === undefined &&
            m.GL.offscreenCanvases[id] === undefined && m.GL.offscreenCanvases.canvas === undefined);
    });

    finish();

    function finish() {
        pageChannels.forEach(channel => channel.close());
        console.log(failures.length ? `\n${failures.length} check(s) failed` : "\nall checks passed");
        process.exit(failures.length ? 1 : 0);
    }
})().catch(error => {
    console.error("harness error:", error);
    process.exit(2);
});
