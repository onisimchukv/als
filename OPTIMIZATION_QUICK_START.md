# Optimization Quick Start Guide

## Current Status

❌ **Optimization features are NOT implemented yet**

The following configuration options exist in `asl.sh` but have no working code:
- `OPTIMIZE_FILESYSTEM`
- `OPTIMIZE_KERNEL`

## What You Need to Do

### Option 1: Implement the Features (Recommended)

Follow the detailed implementation plan in `OPTIMIZATION_IMPLEMENTATION_PLAN.md`

**Steps:**
1. Create `/home/onisi/projects/asl/optimize/` directory
2. Implement the three modules:
   - `optimize_functions.sh` (core utilities)
   - `optimize_filesystem.sh` (filesystem optimizations)
   - `optimize_kernel.sh` (kernel tuning)
3. Update `asl.sh` with CLI commands
4. Update documentation in `docs/CONFIG.md`
5. Update example configurations

### Option 2: Remove the Features

If you don't want to implement optimizations:

1. **Remove from `asl.sh`:**
   ```bash
   # Delete these lines from asl.sh (around line 398-399):
   OPTIMIZE_FILESYSTEM=false
   OPTIMIZE_KERNEL=false
   ```

2. **Update documentation:**
   - Remove optimization references from `docs/CONFIG.md`
   - Remove optimization mentions from example configs

3. **Update help text:**
   - Remove `--skip opt` from help messages

### Option 3: Keep as Placeholder

If you want to keep the options for future implementation:

1. Add comments explaining they're not implemented:
   ```bash
   # TODO: Implement filesystem optimization
   # OPTIMIZE_FILESYSTEM=false
   # OPTIMIZE_KERNEL=false
   ```

2. Update documentation to note they're experimental/unavailable

## Implementation Priority

| Task | Priority | Effort |
|------|----------|--------|
| Create optimize directory structure | High | 10 min |
| Implement optimize_functions.sh | High | 2-3 hours |
| Implement optimize_filesystem.sh | Medium | 2-3 hours |
| Implement optimize_kernel.sh | Medium | 2-3 hours |
| Update asl.sh CLI | Medium | 1 hour |
| Update documentation | Low | 1-2 hours |
| Update example configs | Low | 30 min |
| Testing | Medium | 2-3 hours |

**Total Estimated Time:** 12-18 hours

## Quick Commands for Implementation

```bash
# 1. Create directory structure
mkdir -p /home/onisi/projects/asl/optimize

# 2. Create core module
nano /home/onisi/projects/asl/optimize/optimize_functions.sh

# 3. Create filesystem module
nano /home/onisi/projects/asl/optimize/optimize_filesystem.sh

# 4. Create kernel module
nano /home/onisi/projects/asl/optimize/optimize_kernel.sh

# 5. Test (when done)
sudo asl optimize --help
sudo asl optimize filesystem
sudo asl optimize kernel
sudo asl optimize status
```

## Common Issues & Solutions

### Issue: "Operation not permitted"
**Solution:** Run as root or use sudo

### Issue: "File not found"
**Solution:** Check that modules are sourced correctly in asl.sh

### Issue: "Syntax error"
**Solution:** Ensure bash is available and script has execute permissions

### Issue: "Setting not applied"
**Solution:** Check if dry-run mode is enabled, verify file permissions

## Verification

After implementation, verify with:

```bash
# Check modules exist
ls -la /home/onisi/projects/asl/optimize/

# Check CLI help
sudo asl optimize --help

# Test filesystem optimization
sudo asl optimize filesystem

# Check status
sudo asl optimize status
```

## Resources

- Full implementation plan: `OPTIMIZATION_IMPLEMENTATION_PLAN.md`
- Analysis report: `OPTIMIZATION_ANALYSIS.md`
- Context7 documentation: https://opencode.ai/v2/docs/
