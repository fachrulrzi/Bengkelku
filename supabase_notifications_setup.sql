-- 1. NOTIFICATIONS TABLE
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    title VARCHAR NOT NULL,
    message TEXT NOT NULL,
    is_read BOOLEAN DEFAULT false NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Enable RLS for notifications
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if any
DROP POLICY IF EXISTS "Users can view their own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can update their own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can delete their own notifications" ON public.notifications;
DROP POLICY IF EXISTS "System can insert notifications" ON public.notifications;

-- Create policies for notifications
CREATE POLICY "Users can view their own notifications"
ON public.notifications FOR SELECT
TO authenticated
USING (auth.uid() = user_id);

CREATE POLICY "Users can update their own notifications"
ON public.notifications FOR UPDATE
TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete their own notifications"
ON public.notifications FOR DELETE
TO authenticated
USING (auth.uid() = user_id);

CREATE POLICY "System can insert notifications"
ON public.notifications FOR INSERT
TO authenticated, service_role
WITH CHECK (true);


-- 2. TRIGGER FOR ORDERS STATUS CHANGES & PLACEMENTS
CREATE OR REPLACE FUNCTION public.handle_order_notification()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_bengkel_owner_id UUID;
    v_sparepart_name VARCHAR;
BEGIN
    -- A. IF NEW ORDER IS INSERTED (Customer orders product)
    IF (TG_OP = 'INSERT') THEN
        -- Notify Customer
        INSERT INTO public.notifications (user_id, title, message)
        VALUES (
            NEW.user_id,
            'Pesanan Berhasil Dibuat',
            'Pesanan Anda sebesar Rp ' || to_char(NEW.total_price, 'FM999,999,999') || ' telah berhasil dibuat dan sedang menunggu konfirmasi bengkel.'
        );

        -- Find the owner of the workshop for the ordered sparepart
        SELECT b.owner_id, s.name INTO v_bengkel_owner_id, v_sparepart_name
        FROM public.order_items oi
        JOIN public.spareparts s ON oi.sparepart_id = s.id
        JOIN public.bengkels b ON s.bengkel_id = b.id
        WHERE oi.order_id = NEW.id
        LIMIT 1;

        IF v_bengkel_owner_id IS NOT NULL THEN
            INSERT INTO public.notifications (user_id, title, message)
            VALUES (
                v_bengkel_owner_id,
                'Pesanan Masuk Baru',
                'Ada pesanan masuk baru untuk produk "' || COALESCE(v_sparepart_name, 'Produk') || '". Silakan periksa dashboard order Anda.'
            );
        END IF;

    -- B. IF ORDER STATUS IS UPDATED (Bengkel or Courier status updates)
    ELSIF (TG_OP = 'UPDATE' AND OLD.status IS DISTINCT FROM NEW.status) THEN
        -- Notify Customer about status change
        INSERT INTO public.notifications (user_id, title, message)
        VALUES (
            NEW.user_id,
            'Status Pesanan Diperbarui: ' || NEW.status,
            CASE NEW.status
                WHEN 'Diproses' THEN 'Pesanan Anda sedang diproses oleh bengkel.'
                WHEN 'Dikirim' THEN 'Pesanan Anda sedang dikirim oleh kurir.' || COALESCE(' No. Resi: ' || NEW.tracking_number, '')
                WHEN 'Selesai' THEN 'Pesanan Anda telah selesai. Terima kasih telah berbelanja!'
                WHEN 'Dibatalkan' THEN 'Pesanan Anda telah dibatalkan.'
                ELSE 'Status pesanan Anda telah berubah menjadi ' || NEW.status || '.'
            END
        );
    END IF;
    
    RETURN NEW;
END;
$$;

-- Create order trigger
DROP TRIGGER IF EXISTS trg_order_notification ON public.orders;
CREATE TRIGGER trg_order_notification
AFTER INSERT OR UPDATE ON public.orders
FOR EACH ROW
EXECUTE FUNCTION public.handle_order_notification();


-- 3. TRIGGER FOR BENGKELS STATUS CHANGES (Admin Verification Approved/Rejected)
CREATE OR REPLACE FUNCTION public.handle_bengkel_notification()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    -- Notify Workshop Owner on verification status update
    IF (TG_OP = 'UPDATE' AND OLD.status IS DISTINCT FROM NEW.status) THEN
        INSERT INTO public.notifications (user_id, title, message)
        VALUES (
            NEW.owner_id,
            'Status Verifikasi Bengkel: ' || NEW.status,
            CASE NEW.status
                WHEN 'diterima' THEN 'Selamat! Pendaftaran bengkel Anda ("' || NEW.name || '") telah disetujui oleh admin.'
                WHEN 'di tolak' THEN 'Maaf, pendaftaran bengkel Anda ("' || NEW.name || '") ditolak oleh admin. Silakan periksa kembali berkas Anda.'
                ELSE 'Status verifikasi pendaftaran bengkel Anda telah diubah menjadi ' || NEW.status || '.'
            END
        );
    END IF;
    
    RETURN NEW;
END;
$$;

-- Create bengkel verification trigger
DROP TRIGGER IF EXISTS trg_bengkel_notification ON public.bengkels;
CREATE TRIGGER trg_bengkel_notification
AFTER UPDATE ON public.bengkels
FOR EACH ROW
EXECUTE FUNCTION public.handle_bengkel_notification();
