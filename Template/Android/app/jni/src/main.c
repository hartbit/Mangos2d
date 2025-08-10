#define SDL_MAIN_USE_CALLBACKS
#include <SDL3/SDL_main.h>

extern SDL_AppResult GraviMaze_Init(void);
extern SDL_AppResult GraviMaze_Iterate(void);
extern SDL_AppResult GraviMaze_Event(SDL_Event *event);
extern void GraviMaze_Quit(SDL_AppResult result);

SDL_AppResult SDL_AppInit(void **appstate, int argc, char **argv) {
    return GraviMaze_Init();
}

SDL_AppResult SDL_AppIterate(void *appstate) {
    return GraviMaze_Iterate();
}

SDL_AppResult SDL_AppEvent(void *appstate, SDL_Event *event) {
    return GraviMaze_Event(event);
}

void SDL_AppQuit(void *appstate, SDL_AppResult result) {
    return GraviMaze_Quit(result);
}