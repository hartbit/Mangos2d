#define SDL_MAIN_USE_CALLBACKS
#include <SDL3/SDL_main.h>

extern SDL_AppResult Init(void);
extern SDL_AppResult Iterate(void);
extern SDL_AppResult Event(SDL_Event *event);
extern void Quit(SDL_AppResult result);

SDL_AppResult SDL_AppInit(void **appstate, int argc, char **argv) {
    return Init();
}

SDL_AppResult SDL_AppIterate(void *appstate) {
    return Iterate();
}

SDL_AppResult SDL_AppEvent(void *appstate, SDL_Event *event) {
    return Event(event);
}

void SDL_AppQuit(void *appstate, SDL_AppResult result) {
    return Quit(result);
}
