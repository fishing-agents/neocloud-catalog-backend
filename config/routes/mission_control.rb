# SPDX-License-Identifier: MIT
authenticate :user, lambda { |u| u.developer? } do
  mount MissionControl::Jobs::Engine => "/developers/jobs"
end
