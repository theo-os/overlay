#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <mutex>
#include <unistd.h>

// Standard ld-plugin ABI definitions (compatible with GCC/LLVM plugin-api.h)
enum ld_plugin_status { LDPS_OK = 0, LDPS_NO_SYMS, LDPS_BAD_HANDLE, LDPS_ERR };
enum ld_plugin_tag {
  LDPT_NULL = 0,
  LDPT_API_VERSION = 1,
  LDPT_GOLD_VERSION = 2,
  LDPT_LINKER_OUTPUT = 3,
  LDPT_OPTION = 4,
  LDPT_REGISTER_CLAIM_FILE_HOOK = 5,
  LDPT_REGISTER_ALL_SYMBOLS_READ_HOOK = 6,
  LDPT_REGISTER_CLEANUP_HOOK = 7,
  LDPT_ADD_SYMBOLS = 8,
  LDPT_GET_SYMBOLS = 9,
  LDPT_ADD_INPUT_FILE = 10,
  LDPT_MESSAGE = 11,
  LDPT_GET_INPUT_FILE = 12,
  LDPT_RELEASE_INPUT_FILE = 13,
  LDPT_ADD_INPUT_LIBRARY = 14,
  LDPT_OUTPUT_NAME = 15,
  LDPT_SET_EXTRA_LIBRARY_PATH = 16,
  LDPT_GNU_LD_VERSION = 17,
  LDPT_GET_VIEW = 18,
  LDPT_GET_INPUT_SECTION_COUNT = 19,
  LDPT_GET_INPUT_SECTION_TYPE = 20,
  LDPT_GET_INPUT_SECTION_NAME = 21,
  LDPT_GET_INPUT_SECTION_CONTENTS = 22,
  LDPT_UPDATE_SECTION_ORDER = 23,
  LDPT_ALLOW_SECTION_ORDERING = 24,
  LDPT_ALLOW_UNIQUE_SEGMENT_FOR_SECTIONS = 25,
  LDPT_UNIQUE_SEGMENT_FOR_SECTIONS = 26,
  LDPT_GET_SYMBOLS_V2 = 27,
  LDPT_GET_INPUT_SECTION_ALIGNMENT = 28,
  LDPT_GET_INPUT_SECTION_SIZE = 29,
  LDPT_REGISTER_NEW_INPUT_HOOK = 30,
  LDPT_GET_WRAP_SYMBOLS = 31,
  LDPT_ADD_SYMBOLS_V2 = 32,
  LDPT_GET_API_VERSION = 33
};

enum ld_plugin_symbol_resolution {
  LDPR_UNKNOWN = 0,
  LDPR_UNDEF,
  LDPR_PREVAILING_DEF,
  LDPR_PREVAILING_DEF_IRONLY,
  LDPR_PREEMPTED_REG,
  LDPR_PREEMPTED_IR,
  LDPR_RESOLVED_IR,
  LDPR_RESOLVED_EXEC,
  LDPR_RESOLVED_DYN,
  LDPR_PREVAILING_DEF_IRONLY_EXP
};

struct ld_plugin_symbol {
  char *name;
  char *version;
  int def;
  int visibility;
  uint64_t size;
  char *comdat_key;
  int resolution;
};

// Symbol definition kinds (plugin-api.h)
enum { LDPK_DEF = 0, LDPK_WEAK = 1, LDPK_UNDEF = 2, LDPK_COMMON = 3 };
// Symbol visibility (plugin-api.h)
enum { LDPV_DEFAULT = 0, LDPV_PROTECTED = 1, LDPV_HIDDEN = 2, LDPV_INTERNAL = 3 };
// Linker output type (LDPT_LINKER_OUTPUT tv_val, plugin-api.h)
enum ld_plugin_output_file_type {
  LDPO_EXEC = 1,
  LDPO_DYN = 2,
  LDPO_REL = 3
};

struct ld_plugin_input_file {
  const char *name;
  int fd;
  off_t offset;
  off_t filesize;
  void *handle;
};

typedef enum ld_plugin_status (*ld_plugin_claim_file_handler)(
    const struct ld_plugin_input_file *file, int *claimed);
typedef enum ld_plugin_status (*ld_plugin_all_symbols_read_handler)(void);
typedef enum ld_plugin_status (*ld_plugin_cleanup_handler)(void);

struct ld_plugin_tv {
  enum ld_plugin_tag tv_tag;
  union {
    int tv_val;
    const char *tv_string;
    void *tv_register_claim_file;
    void *tv_register_all_symbols_read;
    void *tv_register_cleanup;
    void *tv_add_symbols;
    void *tv_get_symbols;
    void *tv_add_input_file;
    void *tv_message;
    void *tv_get_view;
  } tv_u;
};

// Host callbacks populated during onload()
static ld_plugin_status (*add_symbols_fn)(void *handle, int nsyms,
                                          const struct ld_plugin_symbol *syms);
static ld_plugin_status (*get_symbols_fn)(void *handle, int nsyms,
                                          struct ld_plugin_symbol *syms);
static ld_plugin_status (*add_input_file_fn)(const char *pathname);
static ld_plugin_status (*get_view_fn)(void *handle, const void **viewp);
static int output_type; // LDPO_* recorded from LDPT_LINKER_OUTPUT

// LLVM LTO Headers
#include "llvm/LTO/LTO.h"
#include "llvm/Support/MemoryBuffer.h"
#include "llvm/Support/TargetSelect.h"

struct ClaimedModule {
  void *handle;
  // InputFile keeps a MemoryBufferRef into the buffer it was created from, so
  // the bitcode must outlive it. The linker-owned get_view() buffer is only
  // guaranteed valid during the claim callback, hence the private copy.
  std::vector<char> bc;
  std::unique_ptr<llvm::lto::InputFile> input;
  std::vector<ld_plugin_symbol> syms;
};

static std::vector<ClaimedModule> modules;
static std::vector<std::string> temp_objs;

static ld_plugin_status claim_file_hook(const struct ld_plugin_input_file *file,
                                        int *claimed) {
  const void *view = nullptr;
  if (!get_view_fn || get_view_fn(file->handle, &view) != LDPS_OK || !view)
    return LDPS_OK;

  // Check LLVM bitcode magic bytes (0x42 0x43 0xC0 0xDE or wrapper 0x0B 0x17
  // 0xC0 0xDE)
  const auto *bytes = static_cast<const uint8_t *>(view);
  if (file->filesize < 4)
    return LDPS_OK;
  bool is_bc = (bytes[0] == 0x42 && bytes[1] == 0x43 && bytes[2] == 0xC0 &&
                bytes[3] == 0xDE) ||
               (bytes[0] == 0x0B && bytes[1] == 0x17 && bytes[2] == 0xC0 &&
                bytes[3] == 0xDE);
  if (!is_bc) {
    *claimed = 0;
    return LDPS_OK;
  }

  ClaimedModule mod;
  mod.handle = file->handle;
  mod.bc.assign(static_cast<const char *>(view),
                static_cast<const char *>(view) + file->filesize);
  llvm::StringRef buf(mod.bc.data(), mod.bc.size());
  auto input_or_err = llvm::lto::InputFile::create(
      llvm::MemoryBufferRef(buf, file->name ? file->name : "bitcode"));
  if (!input_or_err) {
    llvm::consumeError(input_or_err.takeError());
    return LDPS_ERR;
  }
  mod.input = std::move(*input_or_err);

  for (const auto &sym : mod.input->symbols()) {
    ld_plugin_symbol s{};
    s.name = strdup(sym.getName().str().c_str());
    s.def = sym.isUndefined() ? LDPK_UNDEF
            : sym.isCommon()  ? LDPK_COMMON
            : sym.isWeak() ? LDPK_WEAK
                                              : LDPK_DEF;
    if (sym.isCommon())
      s.size = sym.getCommonSize();
    s.visibility = LDPV_DEFAULT; // plugin does not see linker visibility
    if (sym.getComdatIndex() != -1) {
      const auto &comdat_table = mod.input->getComdatTable();
      s.comdat_key = strdup(comdat_table[sym.getComdatIndex()].first.str().c_str());
    }
    mod.syms.push_back(s);
  }

  if (!mod.syms.empty() && add_symbols_fn)
    add_symbols_fn(file->handle, mod.syms.size(), mod.syms.data());

  modules.push_back(std::move(mod));
  *claimed = 1;
  return LDPS_OK;
}

static ld_plugin_status all_symbols_read_hook(void) {
  if (modules.empty())
    return LDPS_OK;

  llvm::lto::Config conf;
  llvm::lto::ThinBackend backend = llvm::lto::createInProcessThinBackend(
      llvm::heavyweight_hardware_concurrency());
  llvm::lto::LTO lto(std::move(conf), std::move(backend));

  for (auto &mod : modules) {
    if (!mod.syms.empty() && get_symbols_fn)
      get_symbols_fn(mod.handle, mod.syms.size(), mod.syms.data());

    std::vector<llvm::lto::SymbolResolution> resolutions(mod.syms.size());
    for (size_t i = 0; i < mod.syms.size(); ++i) {
      int r = mod.syms[i].resolution;
      resolutions[i].Prevailing =
          (r == LDPR_PREVAILING_DEF || r == LDPR_PREVAILING_DEF_IRONLY ||
           r == LDPR_PREVAILING_DEF_IRONLY_EXP);
      resolutions[i].VisibleToRegularObj =
          (r == LDPR_PREVAILING_DEF || r == LDPR_PREVAILING_DEF_IRONLY_EXP ||
           r == LDPR_RESOLVED_EXEC || r == LDPR_RESOLVED_DYN);
      // IRONLY_EXP means the linker may still export the symbol dynamically
      // (e.g. a DSO's dynsym), so it must not be internalized: keep it
      // "export dynamic" and do not treat the definition as final.
      resolutions[i].ExportDynamic = (r == LDPR_PREVAILING_DEF_IRONLY_EXP);
      if (output_type == LDPO_DYN) {
        // In a shared library only a plain IRONLY (linker promised it will
        // not appear in dynsym) may be internalized.
        resolutions[i].FinalDefinitionInLinkageUnit =
            (r == LDPR_PREVAILING_DEF_IRONLY);
      } else {
        resolutions[i].FinalDefinitionInLinkageUnit =
            (r == LDPR_PREVAILING_DEF_IRONLY ||
             r == LDPR_PREVAILING_DEF_IRONLY_EXP || r == LDPR_RESOLVED_IR ||
             r == LDPR_RESOLVED_EXEC);
      }
    }

    if (auto err = lto.add(std::move(mod.input), resolutions)) {
      llvm::consumeError(std::move(err));
      return LDPS_ERR;
    }
  }

  // add_stream may be invoked concurrently by ThinLTO backend threads, so
  // temp_objs must be guarded.
  std::mutex temp_objs_mutex;

  auto add_stream = [&](size_t task, const llvm::Twine &)
      -> llvm::Expected<std::unique_ptr<llvm::CachedFileStream>> {
    std::string path = "/tmp/bald_lto_" + std::to_string(getpid()) + "_" +
                       std::to_string(task) + ".o";
    {
      std::lock_guard<std::mutex> lock(temp_objs_mutex);
      temp_objs.push_back(path);
    }
    std::error_code ec;
    auto os = std::make_unique<llvm::raw_fd_ostream>(path, ec);
    if (ec)
      return llvm::errorCodeToError(ec);
    return std::make_unique<llvm::CachedFileStream>(std::move(os), path);
  };

  if (auto err = lto.run(add_stream)) {
    llvm::consumeError(std::move(err));
    return LDPS_ERR;
  }

  for (const auto &path : temp_objs) {
    if (add_input_file_fn(path.c_str()) != LDPS_OK)
      return LDPS_ERR;
  }
  return LDPS_OK;
}

static ld_plugin_status cleanup_hook(void) {
  for (const auto &path : temp_objs)
    std::remove(path.c_str());
  return LDPS_OK;
}

extern "C" __attribute__((visibility("default"))) ld_plugin_status
onload(struct ld_plugin_tv *tv) {
  llvm::InitializeAllTargetInfos();
  llvm::InitializeAllTargets();
  llvm::InitializeAllTargetMCs();
  llvm::InitializeAllAsmParsers();
  llvm::InitializeAllAsmPrinters();

  using RegClaimFn = ld_plugin_status (*)(ld_plugin_claim_file_handler);
  using RegAllReadFn = ld_plugin_status (*)(ld_plugin_all_symbols_read_handler);
  using RegCleanupFn = ld_plugin_status (*)(ld_plugin_cleanup_handler);

  for (; tv && tv->tv_tag != LDPT_NULL; ++tv) {
    switch (tv->tv_tag) {
    case LDPT_LINKER_OUTPUT:
      output_type = tv->tv_u.tv_val;
      break;
    case LDPT_REGISTER_CLAIM_FILE_HOOK:
      reinterpret_cast<RegClaimFn>(tv->tv_u.tv_register_claim_file)(
          claim_file_hook);
      break;
    case LDPT_REGISTER_ALL_SYMBOLS_READ_HOOK:
      reinterpret_cast<RegAllReadFn>(tv->tv_u.tv_register_all_symbols_read)(
          all_symbols_read_hook);
      break;
    case LDPT_REGISTER_CLEANUP_HOOK:
      reinterpret_cast<RegCleanupFn>(tv->tv_u.tv_register_cleanup)(
          cleanup_hook);
      break;
    case LDPT_ADD_SYMBOLS:
      add_symbols_fn =
          reinterpret_cast<decltype(add_symbols_fn)>(tv->tv_u.tv_add_symbols);
      break;
    case LDPT_GET_SYMBOLS:
    case LDPT_GET_SYMBOLS_V2:
      get_symbols_fn =
          reinterpret_cast<decltype(get_symbols_fn)>(tv->tv_u.tv_get_symbols);
      break;
    case LDPT_ADD_INPUT_FILE:
      add_input_file_fn = reinterpret_cast<decltype(add_input_file_fn)>(
          tv->tv_u.tv_add_input_file);
      break;
    case LDPT_GET_VIEW:
      get_view_fn =
          reinterpret_cast<decltype(get_view_fn)>(tv->tv_u.tv_get_view);
      break;
    default:
      break;
    }
  }
  return LDPS_OK;
}
