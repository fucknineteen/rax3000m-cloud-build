# Audit findings and corrections

This revision supersedes every earlier archive.

Corrections made:

1. Replaced the nonexistent/virtual `CONFIG_PACKAGE_mihomo` selection with
   the real stable provider `CONFIG_PACKAGE_mihomo-meta`.
2. Moved OpenClash/Nikki mutual-exclusion hooks after each service's enabled
   check. Disabled services can no longer stop an active service during boot.
3. Removed the RAX3000M profile's default open-source mt76 driver and firmware
   packages from the closed-driver image.
4. Pinned all upstream feeds to exact commits.
5. Added final image-manifest gates for required and forbidden packages.
6. Required exactly one NAND sysupgrade image.
