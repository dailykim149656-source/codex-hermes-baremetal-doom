#include "doom_kernel_demo.h"

#include <stdint.h>

#include "doom_port.h"
#ifdef DOOM_KERNEL_IRQ_SMOKE
#include "interrupts.h"
#endif
#include "serial.h"

void doomgeneric_Create(int argc, char **argv);
void doomgeneric_Tick(void);

static char arg0[] = "doomgeneric";
static char arg_iwad[] = "-iwad";
static char arg_wad[] = "freedoom2.wad";
static char arg_nomonsters[] = "-nomonsters";
static char arg_warp[] = "-warp";
static char arg_episode[] = "1";
static char arg_map[] = "1";
static char arg_skill[] = "-skill";
static char arg_skill_value[] = "1";
static char arg_nogui[] = "-nogui";

static char *doom_kernel_demo_argv[] = {
    arg0,
    arg_iwad,
    arg_wad,
    arg_nomonsters,
    arg_warp,
    arg_episode,
    arg_map,
    arg_skill,
    arg_skill_value,
    arg_nogui,
};

void doom_kernel_demo_smoke_test(void) {
    uint32_t checksum;
#ifdef DOOM_KERNEL_IRQ_SMOKE
    uint32_t irq_ticks_before;
    uint32_t irq_ticks_after;
    uint32_t irq_key_events_before;
    uint32_t irq_key_events_after;
#endif
#ifdef DOOM_KERNEL_INPUT_SMOKE
    uint32_t key_events_before;
#endif
#ifdef DOOM_KERNEL_INTERACTIVE_INPUT_SMOKE
    uint32_t interactive_key_events_before;
    uint32_t interactive_key_events_after;
#endif
#ifdef DOOM_KERNEL_PLAYABLE_SMOKE
    uint32_t playable_key_events_before;
    uint32_t playable_frames_before;
    uint32_t playable_frames_after;
    uint32_t playable_key_events_after;
#endif
#ifdef DOOM_KERNEL_LIVE_DISPLAY_SMOKE
    uint32_t live_frames_before;
    uint32_t live_frames_after;
#endif

#ifdef DOOM_KERNEL_IRQ_SMOKE
    serial_write("DOOM_IRQ_SMOKE_START\n");
    interrupts_runtime_start();
    serial_write("DOOM_IRQ_TIMER_READY\n");
    irq_ticks_before = interrupts_timer_ticks_ms();
    doom_os_sleep_ms(20u);
    irq_ticks_after = interrupts_timer_ticks_ms();
    serial_write("DOOM_IRQ_TIMER_TICKS=");
    serial_write_hex32(interrupts_timer_ticks());
    serial_write("\n");
    if (irq_ticks_after <= irq_ticks_before || interrupts_timer_ticks() < 2u) {
        serial_write("DOOM_IRQ_TIMER_BAD\n");
        interrupts_runtime_stop();
        return;
    }
#endif

    serial_write("DOOM_KERNEL_DEMO_START\n");
    doomgeneric_Create((int)(sizeof(doom_kernel_demo_argv) / sizeof(doom_kernel_demo_argv[0])), doom_kernel_demo_argv);
    serial_write("DOOM_KERNEL_CREATE_OK\n");

#ifdef DOOM_KERNEL_IRQ_SMOKE
    irq_key_events_before = doom_os_key_event_count();
    serial_write("DOOM_IRQ_INPUT_READY\n");
    for (unsigned int i = 0; i < 400u &&
         (doom_os_key_event_count() - irq_key_events_before) < 2u; ++i) {
        doomgeneric_Tick();
        doom_os_sleep_ms(10u);
    }

    irq_key_events_after = doom_os_key_event_count();
    serial_write("DOOM_IRQ_INPUT_EVENTS=");
    serial_write_hex32(irq_key_events_after - irq_key_events_before);
    serial_write("\n");
    serial_write("DOOM_IRQ_KEYBOARD_EVENTS=");
    serial_write_hex32(interrupts_keyboard_events());
    serial_write("\n");
    serial_write("DOOM_IRQ_INPUT_LAST_KEY=");
    serial_write_hex32(doom_os_last_key());
    serial_write("\n");
    if ((irq_key_events_after - irq_key_events_before) >= 2u &&
        interrupts_keyboard_events() >= 2u &&
        doom_os_last_key() != 0u) {
        serial_write("DOOM_IRQ_INPUT_OK\n");
        serial_write("DOOM_IRQ_OK\n");
    } else {
        serial_write("DOOM_IRQ_INPUT_BAD\n");
        interrupts_runtime_stop();
        return;
    }
#endif

#ifdef DOOM_KERNEL_INPUT_SMOKE
    key_events_before = doom_os_key_event_count();
    serial_write("DOOM_KERNEL_INPUT_READY\n");
    for (unsigned int i = 0; i < 200u && doom_os_key_event_count() == key_events_before; ++i) {
        doomgeneric_Tick();
        doom_os_sleep_ms(10u);
    }

    if (doom_os_key_event_count() > key_events_before) {
        serial_write("DOOM_KERNEL_INPUT_LAST_KEY=");
        serial_write_hex32(doom_os_last_key());
        serial_write("\n");
        serial_write("DOOM_KERNEL_INPUT_OK\n");
    } else {
        serial_write("DOOM_KERNEL_INPUT_BAD\n");
    }
#endif

#ifdef DOOM_KERNEL_INTERACTIVE_INPUT_SMOKE
    interactive_key_events_before = doom_os_key_event_count();
    serial_write("DOOM_KERNEL_INTERACTIVE_INPUT_READY\n");
    for (unsigned int i = 0; i < 1200u &&
         (doom_os_key_event_count() - interactive_key_events_before) < 16u; ++i) {
        doomgeneric_Tick();
        doom_os_sleep_ms(10u);
    }

    interactive_key_events_after = doom_os_key_event_count();
    serial_write("DOOM_KERNEL_INTERACTIVE_INPUT_EVENTS=");
    serial_write_hex32(interactive_key_events_after - interactive_key_events_before);
    serial_write("\n");
    serial_write("DOOM_KERNEL_INTERACTIVE_INPUT_LAST_KEY=");
    serial_write_hex32(doom_os_last_key());
    serial_write("\n");
    if ((interactive_key_events_after - interactive_key_events_before) >= 16u &&
        doom_os_last_frame_checksum() != 0u) {
        serial_write("DOOM_KERNEL_INTERACTIVE_INPUT_OK\n");
    } else {
        serial_write("DOOM_KERNEL_INTERACTIVE_INPUT_BAD\n");
    }

    serial_write("DOOM_KERNEL_INTERACTIVE_INPUT_CONTINUE\n");
    for (;;) {
        doomgeneric_Tick();
        doom_os_sleep_ms(10u);
    }
#endif

#ifdef DOOM_KERNEL_PLAYABLE_SMOKE
    playable_key_events_before = doom_os_key_event_count();
    playable_frames_before = doom_os_frame_count();
    serial_write("DOOM_KERNEL_PLAYABLE_READY\n");
    for (unsigned int i = 0; i < 320u; ++i) {
        doomgeneric_Tick();
        doom_os_sleep_ms(10u);
    }

    playable_frames_after = doom_os_frame_count();
    playable_key_events_after = doom_os_key_event_count();
    doom_os_request_frame_dump();
    for (unsigned int i = 0; i < 8u && !doom_os_frame_dump_written(); ++i) {
        doomgeneric_Tick();
        doom_os_sleep_ms(10u);
    }
    serial_write("DOOM_KERNEL_PLAYABLE_FRAMES=");
    serial_write_hex32(playable_frames_after - playable_frames_before);
    serial_write("\n");
    serial_write("DOOM_KERNEL_PLAYABLE_KEYS=");
    serial_write_hex32(playable_key_events_after - playable_key_events_before);
    serial_write("\n");
    serial_write("DOOM_KERNEL_PLAYABLE_LAST_KEY=");
    serial_write_hex32(doom_os_last_key());
    serial_write("\n");
    if ((playable_frames_after - playable_frames_before) >= 30u &&
        playable_key_events_after > playable_key_events_before &&
        doom_os_last_frame_checksum() != 0u) {
        serial_write("DOOM_KERNEL_PLAYABLE_OK\n");
    } else {
        serial_write("DOOM_KERNEL_PLAYABLE_BAD\n");
    }
#endif

#ifdef DOOM_KERNEL_LIVE_DISPLAY_SMOKE
    live_frames_before = doom_os_live_display_frame_count();
    serial_write("DOOM_KERNEL_LIVE_DISPLAY_READY\n");
    for (unsigned int i = 0; i < 96u; ++i) {
        doomgeneric_Tick();
        doom_os_sleep_ms(10u);
    }

    live_frames_after = doom_os_live_display_frame_count();
    serial_write("DOOM_KERNEL_LIVE_DISPLAY_FRAMES=");
    serial_write_hex32(live_frames_after - live_frames_before);
    serial_write("\n");
    serial_write("DOOM_KERNEL_LIVE_DISPLAY_CHECKSUM=");
    serial_write_hex32(doom_os_live_display_last_checksum());
    serial_write("\n");
    if ((live_frames_after - live_frames_before) >= 8u &&
        doom_os_live_display_last_checksum() != 0u &&
        doom_os_last_frame_checksum() != 0u) {
        serial_write("DOOM_KERNEL_LIVE_DISPLAY_OK\n");
    } else {
        serial_write("DOOM_KERNEL_LIVE_DISPLAY_BAD\n");
    }
#endif

    for (unsigned int i = 0; i < 3u; ++i) {
        doomgeneric_Tick();
    }

    checksum = doom_os_last_frame_checksum();
    serial_write("DOOM_KERNEL_REAL_FRAME_CHECKSUM=");
    serial_write_hex32(checksum);
    serial_write("\n");

    if (checksum != 0u) {
        serial_write("DOOM_KERNEL_DEMO_OK\n");
    } else {
        serial_write("DOOM_KERNEL_DEMO_BAD_FRAME\n");
    }
#ifdef DOOM_KERNEL_IRQ_SMOKE
    interrupts_runtime_stop();
#endif
}
