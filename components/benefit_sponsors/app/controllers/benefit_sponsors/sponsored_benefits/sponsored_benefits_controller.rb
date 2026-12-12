# frozen_string_literal: true

module BenefitSponsors
  module SponsoredBenefits
    class SponsoredBenefitsController < ApplicationController

      layout "two_column"

      before_action :authorize_package_employer!

      # before_action :find_benefit_application, :find_employer

      def new
        @sponsored_benefit_form = BenefitSponsors::Forms::SponsoredBenefitForm.for_new_benefit(params.permit(:kind, :benefit_sponsorship_id, :benefit_application_id, :benefit_package_id))
      end

      def create
        @sponsored_benefit_form = BenefitSponsors::Forms::SponsoredBenefitForm.for_create(identifier_params.merge(sponsored_benefits_params))

        if @sponsored_benefit_form.save
          flash[:notice] = "Benefit Package successfully created."
          if params["estimated_employee_costs"] == "true"
            redirect_to estimated_employee_cost_details_benefit_sponsorship_benefit_application_benefit_package_path(@sponsored_benefit_form.benefit_sponsorship_id, @sponsored_benefit_form.benefit_application_id,
                                                                                                                     @sponsored_benefit_form.benefit_package_id, kind: params["sponsored_benefits"]["kind"])
          else
            redirect_to profiles_employers_employer_profile_path(@sponsored_benefit_form.service.profile, :tab => 'benefits')
          end
        else
          flash[:error] = error_messages(@sponsored_benefit_form)
          render :new
        end
      end

      def edit
        @sponsored_benefit_form = BenefitSponsors::Forms::SponsoredBenefitForm.for_edit(params.permit(:kind, :benefit_sponsorship_id, :benefit_application_id, :benefit_package_id, :id))
      end

      def update
        @sponsored_benefit_form = BenefitSponsors::Forms::SponsoredBenefitForm.for_update(identifier_params.merge(sponsored_benefits_params))
        if @sponsored_benefit_form.update
          flash[:notice] = "Benefit Package successfully updated."
          if params["estimated_employee_costs"] == "true"
            redirect_to estimated_employee_cost_details_benefit_sponsorship_benefit_application_benefit_package_path(@sponsored_benefit_form.benefit_sponsorship_id, @sponsored_benefit_form.benefit_application_id,
                                                                                                                     @sponsored_benefit_form.benefit_package_id,  kind: params["sponsored_benefits"]["kind"])
          else
            redirect_to profiles_employers_employer_profile_path(@sponsored_benefit_form.service.profile, :tab => 'benefits')
          end
        else
          flash[:error] = error_messages(@sponsored_benefit_form)
          render :edit
        end
      end

      def destroy
        @sponsored_benefit_form = BenefitSponsors::Forms::SponsoredBenefitForm.for_destroy(params.permit(:kind, :benefit_sponsorship_id, :benefit_application_id, :benefit_package_id, :id))

        if @sponsored_benefit_form.destroy
          flash[:notice] = "Dental Benefit Package successfully deleted."
          redirect_to profiles_employers_employer_profile_path(@sponsored_benefit_form.service.profile, :tab => 'benefits')
        #  render :js => "window.location = #{profiles_employers_employer_profile_path(@sponsored_benefit_form.service.profile, :tab=>'benefits').to_json}"
        else
          flash[:error] = error_messages(@sponsored_benefit_form)
        #  render :js => "window.location = #{profiles_employers_employer_profile_path(@sponsored_benefit_form.service.profile, :tab=>'benefits').to_json}"
        end
      end

      def calculate_employer_contributions
        @employer_contributions = BenefitSponsors::Forms::SponsoredBenefitForm.for_calculating_employer_contributions(benefit_params)
        render json: @employer_contributions
      end

      def calculate_employee_cost_details
        @employee_cost_details = BenefitSponsors::Forms::SponsoredBenefitForm.for_calculating_employee_cost_details(benefit_params)
        render json: @employee_cost_details.to_json
      end

      private

      # Every action works on one benefit package (the :benefit_package_id in the route), and the
      # service loads and saves that same package, so this checks the employer that owns it.
      def authorize_package_employer!
        employer_profile = employer_for_package(params[:benefit_package_id])
        raise Pundit::NotAuthorizedError, "employer not found" if employer_profile.blank?

        authorize employer_profile, :updateable?
      end

      def employer_for_package(package_id)
        return nil if package_id.blank?

        BenefitSponsors::BenefitPackages::BenefitPackage.find(package_id)&.sponsor_profile
      end

      def error_messages(object)
        object.errors.full_messages.inject(""){|memo, error| "#{memo}<li>#{error}</li>"}.html_safe
      end

      def identifier_params
        params.permit(:id, :benefit_sponsorship_id, :benefit_application_id, :benefit_package_id)
      end

      def sponsored_benefits_params
        params.require(:sponsored_benefits).permit(:id, :kind, :product_option_choice,
                                                   :product_package_kind, :reference_plan_id,
                                                   :sponsor_contribution_attributes => [
                                                     :contribution_levels_attributes => [:id, :is_offered, :display_name, :contribution_factor,:contribution_unit_id]
                                                   ])
      end

      def benefit_params
        product_package_kind = params.require(:sponsored_benefits).require(:sponsored_benefits_attributes).require('0').permit(:product_package_kind)
        params.permit(:benefit_sponsorship_id, :benefit_application_id, :benefit_package_id).merge(sponsored_benefits_params).merge(product_package_kind)
      end
    end
  end
end
