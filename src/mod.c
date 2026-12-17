#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <limits.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

#define MOD_LOCAL_LIBEXEC "/usr/libexec/mod"
#define MOD_VERSION "0.1.0"

typedef enum {
    ACT_NONE = 0,
    ACT_SYNC,
    ACT_UPGRADE,
    ACT_REMOVE,
    ACT_QUERY,
    ACT_LIST,
    ACT_RECONF,
    ACT_PKGDB,
    ACT_BUILD
} mod_action_t;

typedef struct {
    const char *rootdir;
    bool use_target_ld;
    char libexec_dir[PATH_MAX];
    char ld_path[PATH_MAX];
    char lib_dir[PATH_MAX];
} mod_env_t;

static void print_usage(FILE *out) {
    fprintf(out,
        "mod %s (modOS package manager)\n"
        "Usage: mod [options] -<op> [args...]\n\n"
        "Operations:\n"
        "  -S [pkgs...]   Sync repo index and install packages\n"
        "  -u             Sync repo index and full system upgrade\n"
        "  -R <pkgs...>   Remove package(s) and orphaned dependencies\n"
        "  -Q [query]     Search repositories for packages\n"
        "  -L             List installed packages\n"
        "  -C [pkgs...]   Reconfigure packages (all if none specified)\n"
        "  -D             Verify/repair package database\n"
        "  -B <args...>   Build package (mod-create) and update repo index\n"
        "                 or 'mod -B index <dir|pkgs...>' to run mod-rindex\n\n"
        "Options:\n"
        "  -r <rootdir>   Use alternative root directory (default: /)\n"
        "  -y             Assume yes to all prompts\n"
        "  -f             Force operation\n"
        "  -v             Verbose output\n"
        "  -h             Show this help\n",
        MOD_VERSION);
}

static int file_exists_exec(const char *path) {
    return access(path, X_OK) == 0;
}

static int resolve_env(const char *rootdir, mod_env_t *env) {
    char probe[PATH_MAX + 64];
    memset(env, 0, sizeof(*env));
    env->rootdir = (rootdir && rootdir[0]) ? rootdir : "/";

    snprintf(probe, sizeof(probe), "%s/mod-install", MOD_LOCAL_LIBEXEC);
    if (file_exists_exec(probe)) {
        snprintf(env->libexec_dir, sizeof(env->libexec_dir), "%s", MOD_LOCAL_LIBEXEC);
        env->use_target_ld = false;
        return 0;
    }

    if (snprintf(env->libexec_dir, sizeof(env->libexec_dir), "%s/usr/libexec/mod",
                 env->rootdir) >= (int)sizeof(env->libexec_dir))
        return -1;
    snprintf(probe, sizeof(probe), "%s/mod-install", env->libexec_dir);
    if (!file_exists_exec(probe)) {
        fprintf(stderr, "mod: cannot find internal tools in %s or %s\n",
                MOD_LOCAL_LIBEXEC, env->libexec_dir);
        return -1;
    }

    if (snprintf(env->ld_path, sizeof(env->ld_path), "%s/usr/lib/ld-linux-x86-64.so.2",
                 env->rootdir) >= (int)sizeof(env->ld_path))
        return -1;
    if (snprintf(env->lib_dir, sizeof(env->lib_dir), "%s/usr/lib",
                 env->rootdir) >= (int)sizeof(env->lib_dir))
        return -1;
    env->use_target_ld = file_exists_exec(env->ld_path);
    return 0;
}

static int run_exec(const mod_env_t *env, const char *tool, char *const args[], int nargs) {
    char tool_path[PATH_MAX + 64];
    char cert_path[PATH_MAX + 64];
    snprintf(tool_path, sizeof(tool_path), "%s/%s", env->libexec_dir, tool);

    pid_t pid = fork();
    if (pid < 0) {
        perror("fork");
        return 1;
    }
    if (pid == 0) {
        if (env->use_target_ld) {
            snprintf(cert_path, sizeof(cert_path), "%s/etc/ssl/certs/ca-certificates.crt",
                     env->rootdir);
            if (access(cert_path, R_OK) == 0) {
                if (getenv("SSL_CERT_FILE") == NULL)
                    setenv("SSL_CERT_FILE", cert_path, 0);
                if (getenv("SSL_CA_CERT_FILE") == NULL)
                    setenv("SSL_CA_CERT_FILE", cert_path, 0);
            }
        }

        int extra = env->use_target_ld ? 4 : 1;
        char **argv_exec = calloc((size_t)(nargs + extra + 1), sizeof(char *));
        if (!argv_exec)
            _exit(127);

        int idx = 0;
        if (env->use_target_ld) {
            argv_exec[idx++] = (char *)env->ld_path;
            argv_exec[idx++] = (char *)"--library-path";
            argv_exec[idx++] = (char *)env->lib_dir;
        }
        argv_exec[idx++] = tool_path;
        for (int i = 0; i < nargs; i++)
            argv_exec[idx++] = args[i];
        argv_exec[idx] = NULL;

        execv(argv_exec[0], argv_exec);
        fprintf(stderr, "mod: failed to execute %s: %s\n", argv_exec[0], strerror(errno));
        _exit(127);
    }

    int status = 0;
    while (waitpid(pid, &status, 0) < 0) {
        if (errno != EINTR) {
            perror("waitpid");
            return 1;
        }
    }
    if (WIFEXITED(status))
        return WEXITSTATUS(status);
    if (WIFSIGNALED(status))
        return 128 + WTERMSIG(status);
    return 1;
}

static void run_sv_to_dinit(const mod_env_t *env) {
    char hook_path[PATH_MAX + 64];
    snprintf(hook_path, sizeof(hook_path), "%s/sv-to-dinit", env->libexec_dir);
    if (!file_exists_exec(hook_path))
        return;

    pid_t pid = fork();
    if (pid < 0)
        return;
    if (pid == 0) {
        char *argv_hook[] = {hook_path, (char *)env->rootdir, NULL};
        execv(hook_path, argv_hook);
        _exit(127);
    }
    int status = 0;
    while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {}
}

static int run_rindex_cwd(const mod_env_t *env) {
    pid_t pid = fork();
    if (pid < 0)
        return 1;
    if (pid == 0) {
        char cmd[PATH_MAX * 4];
        if (env->use_target_ld) {
            snprintf(cmd, sizeof(cmd),
                "set --; for f in ./*.xbps ./*.mod; do [ -f \"$f\" ] && set -- \"$@\" \"$f\"; done; "
                "[ \"$#\" -eq 0 ] || exec \"%s\" --library-path \"%s\" \"%s/mod-rindex\" -a \"$@\"",
                env->ld_path, env->lib_dir, env->libexec_dir);
        } else {
            snprintf(cmd, sizeof(cmd),
                "set --; for f in ./*.xbps ./*.mod; do [ -f \"$f\" ] && set -- \"$@\" \"$f\"; done; "
                "[ \"$#\" -eq 0 ] || exec \"%s/mod-rindex\" -a \"$@\"",
                env->libexec_dir);
        }
        execl("/bin/sh", "sh", "-c", cmd, (char *)NULL);
        _exit(127);
    }
    int status = 0;
    while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {}
    return WIFEXITED(status) ? WEXITSTATUS(status) : 1;
}

int main(int argc, char **argv) {
    mod_action_t action = ACT_NONE;
    const char *rootdir = NULL;
    bool flag_y = false;
    bool flag_f = false;
    bool flag_v = false;

    char **pos = calloc((size_t)argc + 1, sizeof(char *));
    if (!pos)
        return 1;
    int npos = 0;

    for (int i = 1; i < argc; i++) {
        const char *a = argv[i];
        if (action == ACT_BUILD) {
            pos[npos++] = argv[i];
            continue;
        }
        if (strcmp(a, "--") == 0) {
            for (int j = i + 1; j < argc; j++)
                pos[npos++] = argv[j];
            break;
        }
        if (a[0] == '-' && a[1] != '\0') {
            if (strcmp(a, "--help") == 0 || strcmp(a, "-h") == 0) {
                print_usage(stdout);
                free(pos);
                return 0;
            }
            if (a[1] == 'r' && a[2] == '\0') {
                if (i + 1 >= argc) {
                    fprintf(stderr, "mod: -r requires a root directory\n");
                    free(pos);
                    return 2;
                }
                rootdir = argv[++i];
                continue;
            }
            if (a[1] == 'r' && a[2] != '\0') {
                rootdir = a + 2;
                continue;
            }
            for (const char *p = a + 1; *p; p++) {
                switch (*p) {
                case 'S':
                    if (action != ACT_NONE && action != ACT_SYNC) {
                        fprintf(stderr, "mod: conflicting actions\n");
                        free(pos);
                        return 2;
                    }
                    action = ACT_SYNC;
                    break;
                case 'u':
                    if (action == ACT_NONE || action == ACT_SYNC || action == ACT_UPGRADE)
                        action = ACT_UPGRADE;
                    else {
                        fprintf(stderr, "mod: conflicting actions\n");
                        free(pos);
                        return 2;
                    }
                    break;
                case 'R':
                    if (action != ACT_NONE) {
                        fprintf(stderr, "mod: conflicting actions\n");
                        free(pos);
                        return 2;
                    }
                    action = ACT_REMOVE;
                    break;
                case 'Q':
                    if (action != ACT_NONE) {
                        fprintf(stderr, "mod: conflicting actions\n");
                        free(pos);
                        return 2;
                    }
                    action = ACT_QUERY;
                    break;
                case 'L':
                    if (action != ACT_NONE) {
                        fprintf(stderr, "mod: conflicting actions\n");
                        free(pos);
                        return 2;
                    }
                    action = ACT_LIST;
                    break;
                case 'C':
                    if (action != ACT_NONE) {
                        fprintf(stderr, "mod: conflicting actions\n");
                        free(pos);
                        return 2;
                    }
                    action = ACT_RECONF;
                    break;
                case 'D':
                    if (action != ACT_NONE) {
                        fprintf(stderr, "mod: conflicting actions\n");
                        free(pos);
                        return 2;
                    }
                    action = ACT_PKGDB;
                    break;
                case 'B':
                    if (action != ACT_NONE) {
                        fprintf(stderr, "mod: conflicting actions\n");
                        free(pos);
                        return 2;
                    }
                    action = ACT_BUILD;
                    break;
                case 'y': flag_y = true; break;
                case 'f': flag_f = true; break;
                case 'v': flag_v = true; break;
                case 'h':
                    print_usage(stdout);
                    free(pos);
                    return 0;
                default:
                    fprintf(stderr, "mod: unknown flag '-%c'\n", *p);
                    print_usage(stderr);
                    free(pos);
                    return 2;
                }
            }
        } else {
            pos[npos++] = argv[i];
        }
    }

    if (action == ACT_NONE) {
        print_usage(stderr);
        free(pos);
        return 2;
    }

    mod_env_t env;
    if (resolve_env(rootdir, &env) != 0) {
        free(pos);
        return 1;
    }

    char **args = calloc((size_t)argc + 16, sizeof(char *));
    if (!args) {
        free(pos);
        return 1;
    }
    int n = 0;
    int rc = 0;

    if (action == ACT_SYNC || action == ACT_UPGRADE) {
        args[n++] = (action == ACT_UPGRADE) ? (char *)"-Su" : (char *)"-S";
        if (rootdir) { args[n++] = (char *)"-r"; args[n++] = (char *)rootdir; }
        if (flag_y) args[n++] = (char *)"-y";
        if (flag_f) args[n++] = (char *)"-f";
        if (flag_v) args[n++] = (char *)"-v";
        for (int i = 0; i < npos; i++)
            args[n++] = pos[i];
        rc = run_exec(&env, "mod-install", args, n);
        if (rc == 0 && (action == ACT_UPGRADE || npos > 0))
            run_sv_to_dinit(&env);
    } else if (action == ACT_REMOVE) {
        if (npos == 0) {
            fprintf(stderr, "mod: -R requires at least one package name\n");
            rc = 2;
        } else {
            args[n++] = (char *)"-R";
            if (rootdir) { args[n++] = (char *)"-r"; args[n++] = (char *)rootdir; }
            if (flag_y) args[n++] = (char *)"-y";
            if (flag_f) args[n++] = (char *)"-f";
            if (flag_v) args[n++] = (char *)"-v";
            for (int i = 0; i < npos; i++)
                args[n++] = pos[i];
            rc = run_exec(&env, "mod-remove", args, n);
        }
    } else if (action == ACT_QUERY) {
        args[n++] = (char *)"-Rs";
        if (rootdir) { args[n++] = (char *)"-r"; args[n++] = (char *)rootdir; }
        if (flag_v) args[n++] = (char *)"-v";
        if (npos == 0)
            args[n++] = (char *)"";
        else
            for (int i = 0; i < npos; i++)
                args[n++] = pos[i];
        rc = run_exec(&env, "mod-query", args, n);
    } else if (action == ACT_LIST) {
        args[n++] = (char *)"-l";
        if (rootdir) { args[n++] = (char *)"-r"; args[n++] = (char *)rootdir; }
        if (flag_v) args[n++] = (char *)"-v";
        rc = run_exec(&env, "mod-query", args, n);
    } else if (action == ACT_RECONF) {
        if (rootdir) { args[n++] = (char *)"-r"; args[n++] = (char *)rootdir; }
        if (flag_f) args[n++] = (char *)"-f";
        if (flag_v) args[n++] = (char *)"-v";
        if (npos == 0)
            args[n++] = (char *)"-a";
        else
            for (int i = 0; i < npos; i++)
                args[n++] = pos[i];
        rc = run_exec(&env, "mod-reconfigure", args, n);
    } else if (action == ACT_PKGDB) {
        args[n++] = (char *)"-a";
        if (rootdir) { args[n++] = (char *)"-r"; args[n++] = (char *)rootdir; }
        if (flag_v) args[n++] = (char *)"-v";
        rc = run_exec(&env, "mod-pkgdb", args, n);
    } else if (action == ACT_BUILD) {
        if (npos == 0) {
            fprintf(stderr, "mod: -B requires arguments for mod-create or 'index ...'\n");
            rc = 2;
        } else if (strcmp(pos[0], "index") == 0) {
            for (int i = 1; i < npos; i++)
                args[n++] = pos[i];
            rc = run_exec(&env, "mod-rindex", args, n);
        } else {
            for (int i = 0; i < npos; i++)
                args[n++] = pos[i];
            rc = run_exec(&env, "mod-create", args, n);
            if (rc == 0)
                rc = run_rindex_cwd(&env);
        }
    }

    free(args);
    free(pos);
    return rc;
}
