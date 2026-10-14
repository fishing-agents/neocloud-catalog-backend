# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class Avo::Actions::SuspendInstall < Avo::BaseAction
  self.name = "Suspend install"
  self.message = "Its records leave the next published dataset. Continue?"

  def handle(query:, **)
    query.each(&:suspend!)
    succeed "Suspended #{query.count} install(s)."
  end
end
