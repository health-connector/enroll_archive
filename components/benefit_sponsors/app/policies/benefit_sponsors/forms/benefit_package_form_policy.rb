module BenefitSponsors
  module Forms
    class BenefitPackageFormPolicy < ApplicationPolicy

      attr_reader :benefit_package_form

      def initialize(current_user, benefit_package_form)
        @user = current_user
        @benefit_package_form = benefit_package_form
      end

      # Allowed: the employer's own staff, the employer's broker, and admins who can modify employers.
      # Everyone else is refused. The check runs against the employer that owns the benefit application,
      # which is the application the package is loaded from and saved to.
      def updateable?
        return false if user.blank? || user.person.blank?

        employer = employer_profile
        return false if employer.blank?

        BenefitSponsors::EmployerProfilePolicy.new(user, employer).updateable?
      end

      private

      def employer_profile
        application_id = benefit_package_form.benefit_application_id
        return nil if application_id.blank?

        application = BenefitSponsors::BenefitApplications::BenefitApplication.find(application_id)
        application&.benefit_sponsorship&.profile
      end
    end
  end
end
