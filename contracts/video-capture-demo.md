# Video Capture Demo Contract

Owner: `demo_agent`

## Scope

Dedicated public-demo polish gate that turns QEMU/VNC live-display screendump frames into an animated GIF.

## Completion command

```bash
./evaluate.sh video-capture-demo
```

## PASS criteria

- source QEMU monitor `screendump` PPM frames exist or are regenerated through the public demo gate
- `artifacts/videos/demo.gif` is regenerated with a valid `GIF89a` header
- `artifacts/video_capture_report.md` records source artifacts, frame count, and claim boundary
- log contains `VIDEO_CAPTURE_DEMO_OK`

## Claim boundary

This gate proves a reproducible animated GIF artifact from QEMU monitor screendump frames of the live VNC/display surface. It is not a polished live presentation recording, audio capture, or real hardware video proof.
