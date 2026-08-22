-- Run this in your Supabase SQL Editor to fix the infinite recursion!

-- 1. Drop the offending policies
DROP POLICY IF EXISTS "stores_select" ON stores;
DROP POLICY IF EXISTS "store_staff_select" ON store_staff;

-- 2. Re-create them using SECURITY DEFINER functions to break the RLS cycle
CREATE POLICY "stores_select" ON stores
  FOR SELECT TO authenticated
  USING (
    owner_id = auth.uid()
    OR 
    -- Use a subquery that only checks user_id. Since user_id = auth.uid() is allowed by store_staff's base rule, this won't recurse.
    -- Or better, since we already have the `is_store_member` security definer function:
    is_store_member(id)
  );

CREATE POLICY "store_staff_select" ON store_staff
  FOR SELECT TO authenticated
  USING (
    user_id = auth.uid()
    OR 
    is_store_member(store_id)
  );
